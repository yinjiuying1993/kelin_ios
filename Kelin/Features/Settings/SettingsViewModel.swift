import Foundation

enum SettingsSheet: Equatable, Sendable {
    case rename
    case aiDisclosure
}

@MainActor
@Observable
final class SettingsViewModel {
    private(set) var spiritName: String
    private(set) var inviteCode: String
    private(set) var ttsOn: Bool
    private(set) var visitOn: Bool
    private(set) var locationWeatherOn: Bool
    private(set) var remoteSearchOn: Bool
    private(set) var friendCount: Int
    private(set) var copiedInviteCode = false
    private(set) var bannerMessage: String?
    private(set) var locationPermissionDenied: Bool

    var draftName: String
    var presentedSheet: SettingsSheet?
    var pendingDanger: SettingsDangerAction?
    var pendingPermission: PermissionKind?

    private(set) var serverPreset: APIServerPreset
    let showsServerSwitch: Bool
    let spiritID: UUID
    let appVersion: String
    let isOffline: Bool
    let usesRemoteSettingsAPI: Bool
    private let settingsService: (any SettingsServiceProtocol)?
    private let memoryService: (any MemoryServiceProtocol)?
    private let socialService: (any SocialServiceProtocol)?
    private let clientIDs: P16P20ClientIDStore?
    private let accountUserID: UUID?
    private let onPatch: ((SessionPatch) -> Void)?
    private let onAccountDeleted: (() async -> Void)?
    private let onRefreshSnapshot: (() async throws -> Int)?
    private let onFriendCount: ((Int) -> Void)?
    private let onSelectServer: ((APIServerPreset) async -> Bool)?
    private var snapshotVersion: Int

    var spiritIDDisplay: String {
        SettingsPresentationRules.displaySpiritID(spiritID)
    }

    var effectiveLocationWeatherOn: Bool {
        locationWeatherOn && !locationPermissionDenied
    }

    var showsDangerConfirm: Bool {
        get { pendingDanger != nil }
        set {
            if !newValue {
                pendingDanger = nil
            }
        }
    }

    var showsPermissionHelp: Bool {
        get { pendingPermission != nil }
        set {
            if !newValue {
                pendingPermission = nil
            }
        }
    }

    init(
        spiritName: String,
        spiritID: UUID,
        inviteCode: String,
        preferences: SpiritPreferences,
        friendCount: Int,
        isOffline: Bool,
        usesRemoteSettingsAPI: Bool = false,
        locationPermissionDenied: Bool = false,
        appVersion: String = SettingsDraftFixtures.appVersion,
        snapshotVersion: Int = 0,
        settingsService: (any SettingsServiceProtocol)? = nil,
        memoryService: (any MemoryServiceProtocol)? = nil,
        socialService: (any SocialServiceProtocol)? = nil,
        clientIDs: P16P20ClientIDStore? = nil,
        accountUserID: UUID? = nil,
        onPatch: ((SessionPatch) -> Void)? = nil,
        onAccountDeleted: (() async -> Void)? = nil,
        onRefreshSnapshot: (() async throws -> Int)? = nil,
        onFriendCount: ((Int) -> Void)? = nil,
        showsServerSwitch: Bool = false,
        serverPreset: APIServerPreset = .local,
        onSelectServer: ((APIServerPreset) async -> Bool)? = nil
    ) {
        let remote = usesRemoteSettingsAPI && settingsService != nil
        let resolvedName = spiritName.isEmpty && !remote
            ? SettingsDraftFixtures.sampleName
            : spiritName
        let resolvedInvite = inviteCode.isEmpty && !remote
            ? SettingsDraftFixtures.sampleInviteCode
            : inviteCode
        self.spiritName = resolvedName
        self.spiritID = spiritID
        self.inviteCode = resolvedInvite
        ttsOn = preferences.ttsOn
        visitOn = preferences.visitOn
        locationWeatherOn = preferences.locationWeatherOn
        remoteSearchOn = preferences.remoteSearchOn
        self.friendCount = friendCount
        self.isOffline = isOffline
        self.usesRemoteSettingsAPI = usesRemoteSettingsAPI && settingsService != nil
        self.locationPermissionDenied = locationPermissionDenied
        self.appVersion = appVersion
        self.snapshotVersion = snapshotVersion
        self.settingsService = settingsService
        self.memoryService = memoryService
        self.socialService = socialService
        self.clientIDs = clientIDs
        self.accountUserID = accountUserID
        self.onPatch = onPatch
        self.onAccountDeleted = onAccountDeleted
        self.onRefreshSnapshot = onRefreshSnapshot
        self.onFriendCount = onFriendCount
        self.showsServerSwitch = showsServerSwitch
        self.serverPreset = serverPreset
        self.onSelectServer = onSelectServer
        draftName = resolvedName
    }

    func selectServer(_ preset: APIServerPreset) {
        guard showsServerSwitch, preset != serverPreset else { return }
        serverPreset = preset
        APIServerPreference.select(preset)
        bannerMessage = String(localized: "已切换到\(preset.title)")
        Task {
            let connected = await onSelectServer?(preset) ?? true
            if !connected {
                bannerMessage = String(localized: "已切换到\(preset.title)，这次没有连上")
            }
        }
    }

    func copyInviteCode() {
        copiedInviteCode = true
        bannerMessage = String(localized: "邀请码已复制")
    }

    func refreshFriendCount() async {
        guard usesRemoteSettingsAPI, let socialService else { return }
        do {
            let friends = try await fetchAllFriends(using: socialService)
            friendCount = friends.count
            onFriendCount?(friends.count)
        } catch {
            KelinLog.api.error(
                "settings_friends_refresh_failed error_code=\((error as? AppError ?? .unknown(requestID: "")).diagnosticCode)"
            )
        }
    }

    func setTTSOn(_ enabled: Bool) {
        let previous = ttsOn
        ttsOn = enabled
        patch(
            key: P16P20ClientIDStore.settingsTTSKey,
            preferences: PreferencesPatchDTO(ttsOn: enabled),
            rollback: { self.ttsOn = previous }
        )
    }

    func setVisitOn(_ enabled: Bool) {
        let previous = visitOn
        visitOn = enabled
        patch(
            key: P16P20ClientIDStore.settingsVisitKey,
            preferences: PreferencesPatchDTO(visitOn: enabled),
            rollback: { self.visitOn = previous }
        )
    }

    func setLocationWeatherOn(_ enabled: Bool) {
        if enabled, locationPermissionDenied {
            pendingPermission = .location
            return
        }
        let previous = locationWeatherOn
        locationWeatherOn = enabled
        patch(
            key: P16P20ClientIDStore.settingsLocationKey,
            preferences: PreferencesPatchDTO(locationWeatherOn: enabled),
            rollback: { self.locationWeatherOn = previous }
        )
    }

    func setRemoteSearchOn(_ enabled: Bool) {
        let previous = remoteSearchOn
        remoteSearchOn = enabled
        patch(
            key: P16P20ClientIDStore.settingsSearchKey,
            preferences: PreferencesPatchDTO(remoteSearchOn: enabled),
            rollback: { self.remoteSearchOn = previous }
        )
    }

    func commitRename() {
        do {
            let name = try SettingsPresentationRules.validateName(draftName)
            let previous = spiritName
            spiritName = name
            presentedSheet = nil
            patch(key: P16P20ClientIDStore.settingsNameKey, name: name, rollback: { self.spiritName = previous })
        } catch {
            bannerMessage = String(localized: "名字还没写好")
        }
    }

    func confirmDanger() {
        let action = pendingDanger
        pendingDanger = nil
        Task { await performConfirmedDanger(action) }
    }

    func performConfirmedDanger(_ action: SettingsDangerAction?) async {
        switch action {
        case .clearAllMemories:
            await clearAllMemories()
        case .deleteAccount:
            await deleteAccount()
        case .none:
            break
        }
    }

    func previewPermissionClosed() {
        locationPermissionDenied = true
        locationWeatherOn = true
    }

    func previewCanvasDefaults() {
        spiritName = SettingsDraftFixtures.sampleName
        inviteCode = SettingsDraftFixtures.sampleInviteCode
        ttsOn = false
        visitOn = true
        locationWeatherOn = true
        remoteSearchOn = true
        friendCount = SettingsDraftFixtures.sampleFriendCount
        locationPermissionDenied = false
        draftName = spiritName
    }

    private func markLocalOnlyChange() {
        guard !usesRemoteSettingsAPI else { return }
        bannerMessage = String(localized: "设置接口尚未开通，这一页先按稿展示")
    }

    private func patch(
        key: String,
        name: String? = nil,
        preferences: PreferencesPatchDTO? = nil,
        rollback: @escaping () -> Void,
        afterSuccess: (() async -> Void)? = nil
    ) {
        guard usesRemoteSettingsAPI, let settingsService else {
            markLocalOnlyChange()
            return
        }
        Task {
            do {
                let clientID = try await stableClientID(for: key)
                let patch = try await sendPatch(
                    settingsService: settingsService,
                    expectedVersion: snapshotVersion,
                    name: name,
                    preferences: preferences,
                    clientID: clientID
                )
                snapshotVersion = patch.snapshotVersion
                onPatch?(patch)
                try? await forgetClientID(key)
                await afterSuccess?()
            } catch let error as AppError where error == .conflict {
                do {
                    snapshotVersion = try await onRefreshSnapshot?() ?? snapshotVersion
                    let clientID = try await stableClientID(for: key)
                    let patch = try await sendPatch(
                        settingsService: settingsService,
                        expectedVersion: snapshotVersion,
                        name: name,
                        preferences: preferences,
                        clientID: clientID
                    )
                    snapshotVersion = patch.snapshotVersion
                    onPatch?(patch)
                    try? await forgetClientID(key)
                    await afterSuccess?()
                } catch {
                    rollback()
                    bannerMessage = ErrorCopy.app(error as? AppError ?? .unknown(requestID: "")).message
                }
            } catch {
                rollback()
                bannerMessage = ErrorCopy.app(error as? AppError ?? .unknown(requestID: "")).message
            }
        }
    }

    private func sendPatch(
        settingsService: any SettingsServiceProtocol,
        expectedVersion: Int,
        name: String?,
        preferences: PreferencesPatchDTO?,
        clientID: UUID
    ) async throws -> SessionPatch {
        try await settingsService.patchSpirit(
            expectedVersion: expectedVersion,
            name: name,
            preferences: preferences,
            clientID: clientID
        )
    }

    private func clearAllMemories() async {
        guard !isOffline else {
            bannerMessage = ErrorCopy.app(.networkUnavailable).message
            return
        }
        guard let memoryService else {
            bannerMessage = String(localized: "设置接口尚未开通，记忆不会从这一页清除")
            return
        }
        do {
            let clientID = try await memoryClearClientID()
            let mutation = try await memoryService.clearAll(clientID: clientID)
            onPatch?(mutation.patch)
            if let clientIDs, let accountUserID {
                try? await clientIDs.forget(key: P16P20ClientIDStore.memoryClearKey, accountUserID: accountUserID)
            }
        } catch {
            bannerMessage = ErrorCopy.app(error as? AppError ?? .unknown(requestID: "")).message
        }
    }

    private func memoryClearClientID() async throws -> UUID {
        if let clientIDs, let accountUserID {
            return try await clientIDs.clientID(for: P16P20ClientIDStore.memoryClearKey, accountUserID: accountUserID)
        }
        return UUID()
    }

    private func deleteAccount() async {
        guard usesRemoteSettingsAPI, let settingsService else {
            bannerMessage = String(localized: "注销接口尚未开通，本地数据不会被清除")
            return
        }
        do {
            let clientID = try await stableClientID(for: P16P20ClientIDStore.settingsDeleteAccountKey)
            _ = try await settingsService.deleteAccount(clientID: clientID)
            await onAccountDeleted?()
        } catch {
            bannerMessage = ErrorCopy.app(error as? AppError ?? .unknown(requestID: "")).message
        }
    }

    private func stableClientID(for key: String) async throws -> UUID {
        if let clientIDs, let accountUserID {
            return try await clientIDs.clientID(for: key, accountUserID: accountUserID)
        }
        return UUID()
    }

    private func forgetClientID(_ key: String) async throws {
        guard let clientIDs, let accountUserID else { return }
        try await clientIDs.forget(key: key, accountUserID: accountUserID)
    }

    private func fetchAllFriends(using socialService: any SocialServiceProtocol) async throws -> [Friend] {
        var cursor: String?
        var items: [Friend] = []
        var retriedCursor = false
        while items.count < 500 {
            do {
                let page = try await socialService.listFriends(cursor: cursor, limit: 30)
                items.append(contentsOf: page.items)
                if page.hasMore, let next = page.nextCursor, !next.isEmpty {
                    cursor = next
                } else {
                    break
                }
            } catch let error as AppError where error == .invalidCursor && !retriedCursor {
                retriedCursor = true
                cursor = nil
                items = []
            }
        }
        return items
    }
}
