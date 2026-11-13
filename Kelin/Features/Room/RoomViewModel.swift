import Foundation

enum RoomSceneUpdateEffect: Equatable, Sendable {
    case unchanged
    case immediate
    case crossfade
}

@MainActor
@Observable
final class RoomViewModel {
    private(set) var scene: RoomSceneModel
    private(set) var outgoingScene: RoomSceneModel?
    private(set) var dialogueLine: String?
    private(set) var spiritName: String
    private(set) var moreMenu: RoomMoreMenuModel
    private(set) var recallMessage: String?
    private(set) var isRecalling = false
    private(set) var recallHidden = false
    private var spirit: Spirit
    private var latestMemories: [MemorySummary]
    private let snapshotVersionSource: (any SnapshotVersionReading)?
    private let recallService: (any RecallServiceProtocol)?
    private let clientIDs: P16P20ClientIDStore?
    private let accountUserID: UUID?
    private let onPatch: ((SessionPatch) -> Void)?
    private let onNotAway: (() async -> Void)?
    private let ownSpiritService: (any OwnSpiritRemoteService)?
    private var isOffline: Bool
    private var directoryName: String?
    private var directoryAvatarURL: String?
    private var directoryGeneration = 0
    private var spiritTapSession = RoomSpiritTapSession()
    private var crossfadeTask: Task<Void, Never>?
    private var crossfadeGeneration = 0

    init(
        spirit: Spirit,
        room: RoomSnapshot?,
        isOffline: Bool,
        latestMemories: [MemorySummary] = [],
        snapshotVersionSource: (any SnapshotVersionReading)? = nil,
        recallService: (any RecallServiceProtocol)? = nil,
        clientIDs: P16P20ClientIDStore? = nil,
        accountUserID: UUID? = nil,
        onPatch: ((SessionPatch) -> Void)? = nil,
        onNotAway: (() async -> Void)? = nil,
        ownSpiritService: (any OwnSpiritRemoteService)? = nil
    ) {
        self.spirit = spirit
        self.latestMemories = latestMemories
        self.snapshotVersionSource = snapshotVersionSource
        self.recallService = recallService
        self.clientIDs = clientIDs
        self.accountUserID = accountUserID
        self.onPatch = onPatch
        self.onNotAway = onNotAway
        self.ownSpiritService = ownSpiritService
        self.isOffline = isOffline
        spiritName = spirit.name
        scene = Self.makeScene(
            spirit: spirit,
            room: room,
            isOffline: isOffline
        )
        moreMenu = RoomMoreMenuRules.make(
            spirit: spirit,
            latestMemories: latestMemories
        )
    }

    var snapshotVersion: Int {
        snapshotVersionSource?.snapshotVersion ?? 0
    }

    var topBarSubtitle: String {
        RoomStatusCopy.userFacing(scene.statusText)
    }

    var textStatusLine: String {
        RoomStatusCopy.userFacing(scene.statusText)
    }

    var footerStatusLine: String {
        RoomStatusCopy.userFacing(scene.statusText)
    }

    var showsAwayRecall: Bool {
        scene.primaryState == .away && !recallHidden
    }

    @discardableResult
    func applySnapshotUpdate(
        spirit: Spirit,
        room: RoomSnapshot?,
        isOffline: Bool,
        animated: Bool,
        latestMemories: [MemorySummary] = []
    ) -> RoomSceneUpdateEffect {
        let previousSpiritVersion = self.spirit.version
        let nextScene = Self.makeScene(
            spirit: spirit,
            room: room,
            isOffline: isOffline
        )
        if spirit.id != self.spirit.id {
            directoryName = nil
            directoryAvatarURL = nil
        }
        let nextMenu = makeMoreMenu(
            spirit: spirit,
            latestMemories: latestMemories
        )

        if nextScene == scene && nextMenu == moreMenu {
            if nextScene.primaryState != .away || spirit.version != previousSpiritVersion {
                recallHidden = false
            }
            return .unchanged
        }

        let shouldCrossFade = animated
            && nextScene != scene
            && RoomRefreshRules.shouldCrossFade(from: scene, to: nextScene)

        if nextScene.primaryState != .away || spirit.version != previousSpiritVersion {
            recallHidden = false
            if nextScene.primaryState == .home {
                recallMessage = nil
            }
        }

        self.spirit = spirit
        self.latestMemories = latestMemories
        spiritName = spirit.name
        moreMenu = nextMenu
        self.isOffline = isOffline

        if shouldCrossFade {
            beginCrossfade(to: nextScene)
            return .crossfade
        }

        crossfadeTask?.cancel()
        crossfadeTask = nil
        outgoingScene = nil
        scene = nextScene
        return .immediate
    }

    func refresh(spirit: Spirit, room: RoomSnapshot?, isOffline: Bool) {
        _ = applySnapshotUpdate(
            spirit: spirit,
            room: room,
            isOffline: isOffline,
            animated: false,
            latestMemories: latestMemories
        )
    }

    func action(for hotspot: RoomHotspot) -> RoomHotspotAction {
        if hotspot == .spirit {
            return registerSpiritTap()
        }
        return RoomHotspotRules.action(for: hotspot)
    }

    @discardableResult
    func registerSpiritTap() -> RoomHotspotAction {
        if scene.primaryState == .lost {
            dialogueLine = nil
            spiritTapSession.reset()
            return .openRecallGuide
        }
        if scene.primaryState == .study || scene.primaryState == .away {
            dialogueLine = PresenceShortCopy.line(for: scene.primaryState)
            spiritTapSession.reset()
            return scene.primaryState == .study ? .none : .openSocial
        }

        dialogueLine = nil
        spiritTapSession.reset()
        return .openChat
    }

    func expireSpiritDialogueIfNeeded() {
        guard spiritTapSession.tapCount == 1 else {
            return
        }
        spiritTapSession.expireIfSingleTap()
        dialogueLine = nil
    }

    func submitFoodRecall() {
        guard canSubmitFoodRecall, !isRecalling, !recallHidden else { return }
        isRecalling = true
        Task { await sendFoodRecall() }
    }

    private var canSubmitFoodRecall: Bool {
        scene.primaryState == .away || scene.primaryState == .lost
    }

    private func sendFoodRecall() async {
        defer { isRecalling = false }
        guard canSubmitFoodRecall else { return }
        guard !isOffline else {
            recallMessage = ErrorCopy.app(.networkUnavailable).message
            return
        }
        guard let recallService, let clientIDs, let accountUserID else {
            recallMessage = ErrorCopy.app(.networkUnavailable).message
            return
        }

        recallMessage = nil
        do {
            let clientID = try await clientIDs.clientID(
                for: P16P20ClientIDStore.recallKey,
                accountUserID: accountUserID
            )
            let patch = try await recallService.recallWithFood(clientID: clientID)
            try await clientIDs.forget(key: P16P20ClientIDStore.recallKey, accountUserID: accountUserID)
            onPatch?(patch)
            recallMessage = nil
        } catch {
            let appError = error as? AppError ?? .unknown(requestID: "")
            if !V3WriteMutationRules.isRetryableWithoutNewClientID(appError) {
                try? await clientIDs.forget(
                    key: P16P20ClientIDStore.recallKey,
                    accountUserID: accountUserID
                )
            }
            if appError == .spiritNotAway {
                recallHidden = true
                await onNotAway?()
            }
            recallMessage = ErrorCopy.app(appError).message
        }
    }

    private func beginCrossfade(to nextScene: RoomSceneModel) {
        crossfadeTask?.cancel()
        outgoingScene = scene
        scene = nextScene

        crossfadeGeneration += 1
        let generation = crossfadeGeneration
        crossfadeTask = Task { [weak self] in
            let duration = RoomRefreshRules.crossFadeDuration
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard let self, self.crossfadeGeneration == generation else { return }
                self.outgoingScene = nil
                self.crossfadeTask = nil
            }
        }
    }

    private static func makeScene(
        spirit: Spirit,
        room: RoomSnapshot?,
        isOffline: Bool
    ) -> RoomSceneModel {
        RoomRules.makeScene(
            from: RoomRulesInput(
                spirit: spirit,
                room: room,
                isOffline: isOffline
            )
        )
    }

    func reloadOwnSpiritChrome() async {
        directoryGeneration += 1
        let generation = directoryGeneration
        guard let ownSpiritService, !isOffline else {
            moreMenu = makeMoreMenu(spirit: spirit, latestMemories: latestMemories)
            return
        }
        do {
            let profile = try await ownSpiritService.fetchMine()
            guard generation == directoryGeneration else { return }
            directoryName = profile.displayName
            directoryAvatarURL = profile.avatarURL
        } catch {
            guard generation == directoryGeneration else { return }
        }
        moreMenu = makeMoreMenu(spirit: spirit, latestMemories: latestMemories)
    }

    private func makeMoreMenu(
        spirit: Spirit,
        latestMemories: [MemorySummary]
    ) -> RoomMoreMenuModel {
        RoomMoreMenuRules.make(
            spirit: spirit,
            latestMemories: latestMemories,
            displayName: directoryName,
            avatarURL: directoryAvatarURL
        )
    }
}
