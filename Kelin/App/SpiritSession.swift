import Foundation

/// 已经有精灵之后的会话：房间、聊天、记忆、足迹、设置，以及权威补丁。
@MainActor
final class SpiritSession {
    private weak var app: AppState?
    private var isRecallingLost = false

    private let localStore: LocalStore
    private let bootstrapService: any BootstrapServiceProtocol
    private let chatService: any ChatServiceProtocol
    private let messagesService: any MessagesServiceProtocol
    private let memoryService: any MemoryServiceProtocol
    private let craftService: any CraftServiceProtocol
    private let askService: any AskServiceProtocol
    private let speechService: any SpeechServiceProtocol
    private let socialService: any SocialServiceProtocol
    private let visitCardService: any VisitCardServiceProtocol
    private let settingsService: any SettingsServiceProtocol
    private let recallService: any RecallServiceProtocol
    private let bootstrapCoordinator: BootstrapCoordinator
    private let syncCoordinator: SyncCoordinator?
    private let usesRemoteAPI: Bool
    private let apiBaseURL: URL?

    init(
        localStore: LocalStore,
        bootstrapService: any BootstrapServiceProtocol,
        chatService: any ChatServiceProtocol,
        messagesService: any MessagesServiceProtocol,
        memoryService: any MemoryServiceProtocol,
        craftService: any CraftServiceProtocol,
        askService: any AskServiceProtocol,
        speechService: any SpeechServiceProtocol,
        socialService: any SocialServiceProtocol,
        visitCardService: any VisitCardServiceProtocol,
        settingsService: any SettingsServiceProtocol,
        recallService: any RecallServiceProtocol,
        bootstrapCoordinator: BootstrapCoordinator,
        syncCoordinator: SyncCoordinator?,
        usesRemoteAPI: Bool,
        apiBaseURL: URL?
    ) {
        self.localStore = localStore
        self.bootstrapService = bootstrapService
        self.chatService = chatService
        self.messagesService = messagesService
        self.memoryService = memoryService
        self.craftService = craftService
        self.askService = askService
        self.speechService = speechService
        self.socialService = socialService
        self.visitCardService = visitCardService
        self.settingsService = settingsService
        self.recallService = recallService
        self.bootstrapCoordinator = bootstrapCoordinator
        self.syncCoordinator = syncCoordinator
        self.usesRemoteAPI = usesRemoteAPI
        self.apiBaseURL = apiBaseURL
    }

    func attach(_ app: AppState) {
        self.app = app
    }

    func makeSettingsViewModel() -> SettingsViewModel {
        let app = host
        let spirit = app.sessionStore.snapshot?.spirit
        return SettingsViewModel(
            spiritName: spirit?.name ?? SettingsDraftFixtures.sampleName,
            spiritID: spirit?.id ?? SettingsDraftFixtures.sampleSpiritID,
            inviteCode: spirit?.inviteCode ?? SettingsDraftFixtures.sampleInviteCode,
            preferences: spirit?.preferences ?? SettingsDraftFixtures.defaultPreferences,
            friendCount: app.lastKnownFriendCount,
            isOffline: app.isOffline,
            usesRemoteSettingsAPI: usesRemoteAPI && P16P20ContractManifest.liveHasSpiritPatch,
            snapshotVersion: app.sessionStore.snapshot?.snapshotVersion ?? 0,
            settingsService: settingsService,
            memoryService: memoryService,
            socialService: socialService,
            clientIDs: P16P20ClientIDStore(localStore: localStore),
            accountUserID: app.activeAccountUserID,
            onPatch: { [weak self] patch in
                self?.applyAuthoritativePatch(patch)
            },
            onAccountDeleted: { [weak app] in
                await app?.handleAccountDeleted()
            },
            onRefreshSnapshot: { [weak self] in
                guard let self else { return 0 }
                return try await self.refreshSnapshotVersionForSettings()
            },
            onFriendCount: { [weak app] count in
                app?.lastKnownFriendCount = count
            },
            showsServerSwitch: app.showsAPIServerSwitch,
            serverPreset: APIServerPreference.current(
                fallback: apiBaseURL ?? APIServerPreset.local.url
            ),
            onSelectServer: { [weak self] _ in
                guard let self else { return false }
                return await self.reloadSnapshotFromServer()
            }
        )
    }

    func makeSocialViewModel() -> SocialViewModel {
        let app = host
        return SocialViewModel(
            inviteCode: app.sessionStore.snapshot?.spirit?.inviteCode ?? SocialPresentationRules.sampleInviteCode,
            isOffline: app.isOffline,
            visitEnabled: app.sessionStore.snapshot?.spirit?.preferences.visitOn ?? true,
            usesRemoteSocialAPI: usesRemoteAPI && P16P20ContractManifest.liveHasFriendsRoutes,
            socialService: socialService,
            visitCardService: visitCardService,
            visitAPIBaseURL: apiBaseURL,
            settingsService: settingsService,
            localStore: localStore,
            clientIDs: P16P20ClientIDStore(localStore: localStore),
            accountUserID: app.activeAccountUserID,
            snapshotVersion: app.sessionStore.snapshot?.snapshotVersion ?? 0,
            onPatch: { [weak self] patch in
                self?.applyAuthoritativePatch(patch)
            },
            onFriendCount: { [weak app] count in
                app?.lastKnownFriendCount = count
            }
        )
    }

    func makeRoomViewModel(spirit: Spirit, room: RoomSnapshot?) -> RoomViewModel {
        let app = host
        return RoomViewModel(
            spirit: spirit,
            room: room,
            isOffline: app.isOffline,
            latestMemories: app.sessionStore.snapshot?.latestMemories ?? [],
            snapshotVersionSource: app.sessionStore,
            recallService: recallService,
            clientIDs: P16P20ClientIDStore(localStore: localStore),
            accountUserID: app.activeAccountUserID,
            onPatch: { [weak self] patch in
                self?.applyAuthoritativePatch(patch)
            }
        )
    }

    func makeV3ClientIDStore() -> V3ClientIDStore {
        V3ClientIDStore(localStore: localStore)
    }

    func requireSpiritForV3() throws -> Spirit {
        try V3SpiritGateRules.requireSpirit(snapshot: host.sessionStore.snapshot)
    }

    func makeCraftViewModel() -> CraftViewModel {
        let app = host
        return CraftViewModel(
            craftService: craftService,
            isOffline: app.isOffline,
            hasSpirit: { app.hasSpiritForV3 }
        )
    }

    func makeTeachSkillViewModel() -> TeachSkillViewModel {
        let app = host
        return TeachSkillViewModel(
            craftService: craftService,
            clientIDs: V3ClientIDStore(localStore: localStore),
            accountUserID: { app.activeAccountUserID },
            usesRemoteAPI: usesRemoteAPI,
            isOffline: app.isOffline
        )
    }

    func makeCraftSkillDetailViewModel(
        craftID: String,
        prefetched: CraftSkillDetailContent?
    ) -> CraftSkillDetailViewModel {
        let app = host
        return CraftSkillDetailViewModel(
            craftID: CraftPresentationRules.parseCraftID(craftID),
            prefetched: prefetched,
            craftService: craftService,
            clientIDs: V3ClientIDStore(localStore: localStore),
            accountUserID: { app.activeAccountUserID },
            usesRemoteAPI: usesRemoteAPI,
            isOffline: app.isOffline
        )
    }

    func makeCraftSelfTestViewModel(context: CraftSelfTestContext) -> CraftSelfTestViewModel {
        let app = host
        return CraftSelfTestViewModel(
            context: context,
            craftService: craftService,
            isOffline: app.isOffline
        )
    }

    func makeCraftRedeemViewModel(fallbackTreasury: CraftTreasury) -> CraftRedeemViewModel {
        let app = host
        return CraftRedeemViewModel(
            craftService: craftService,
            usesRemoteAPI: usesRemoteAPI,
            isOffline: app.isOffline,
            fallbackTreasury: fallbackTreasury
        )
    }

    func makeAskMatchingViewModel(questionText: String) -> AskMatchingViewModel {
        let app = host
        return AskMatchingViewModel(
            questionText: questionText,
            askService: askService,
            clientIDs: V3ClientIDStore(localStore: localStore),
            accountUserID: { app.activeAccountUserID },
            usesRemoteAPI: usesRemoteAPI,
            isOffline: app.isOffline
        )
    }

    func makeAskViewModel() -> AskViewModel {
        let app = host
        return AskViewModel(
            askService: askService,
            isOffline: app.isOffline,
            hasSpirit: { app.hasSpiritForV3 },
            usesRemoteAPI: usesRemoteAPI
        )
    }

    func makeAskAllQuestionsViewModel() -> AskAllQuestionsViewModel {
        let app = host
        return AskAllQuestionsViewModel(
            askService: askService,
            isOffline: app.isOffline,
            usesRemoteAPI: usesRemoteAPI
        )
    }

    func makeAskQuestionDetailViewModel(questionID: String) -> AskQuestionDetailViewModel {
        let app = host
        return AskQuestionDetailViewModel(
            questionID: questionID,
            askService: askService,
            usesRemoteAPI: usesRemoteAPI,
            isOffline: app.isOffline
        )
    }

    func makeAskAnswerViewModel(initialContent: AskAnswerContent) -> AskAnswerViewModel {
        let app = host
        return AskAnswerViewModel(
            initialContent: initialContent,
            askService: askService,
            clientIDs: V3ClientIDStore(localStore: localStore),
            accountUserID: { app.activeAccountUserID },
            usesRemoteAPI: usesRemoteAPI,
            isOffline: app.isOffline
        )
    }

    func makeAskReviewViewModel(questionID: String) -> AskReviewViewModel {
        let app = host
        return AskReviewViewModel(
            questionID: questionID,
            askService: askService,
            clientIDs: V3ClientIDStore(localStore: localStore),
            accountUserID: { app.activeAccountUserID },
            usesRemoteAPI: usesRemoteAPI,
            isOffline: app.isOffline
        )
    }

    func spiritID(forAskQuestion questionID: String) async -> String? {
        guard let id = UUID(uuidString: questionID) else { return nil }
        return try? await askService.fetchQuestion(questionID: id).spiritID?.uuidString.lowercased()
    }

    func makeAskSpiritDetailViewModel(spiritID: String) -> AskSpiritDetailViewModel {
        let app = host
        return AskSpiritDetailViewModel(
            spiritID: spiritID,
            askService: askService,
            usesRemoteAPI: usesRemoteAPI,
            isOffline: app.isOffline
        )
    }

    func makeMemoryViewModel() -> MemoryViewModel {
        let app = host
        return MemoryViewModel(
            memories: [],
            spiritName: app.sessionStore.snapshot?.spirit?.name ?? String(localized: "它"),
            isOffline: app.isOffline,
            memoryService: memoryService,
            localStore: localStore,
            clientIDs: MemoryClientIDStore(localStore: localStore),
            accountUserID: app.activeAccountUserID,
            snapshotVersionSource: app.sessionStore,
            onPatch: { [weak self] patch in
                self?.applyAuthoritativePatch(patch)
            }
        )
    }

    func makeChatViewModel() -> ChatViewModel? {
        let app = host
        guard let activeAccountUserID = app.activeAccountUserID else { return nil }

        return ChatViewModel(
            chatService: chatService,
            historyCache: ChatHistoryCache(localStore: localStore),
            localStore: localStore,
            accountUserID: activeAccountUserID,
            speechService: speechService,
            messagesService: messagesService,
            syncCoordinator: syncCoordinator,
            makeContext: {
                ChatSendContext.make(weather: nil)
            },
            snapshotVersionSource: app.sessionStore,
            onPatch: { [weak self] patch in
                self?.applyAuthoritativePatch(patch)
            },
            isAutoTTSEnabled: { [weak app] in
                app?.sessionStore.snapshot?.spirit?.preferences.ttsOn ?? false
            }
        )
    }

    func submitLostFoodRecall() async -> String? {
        let app = host
        guard let spiritStatus = app.sessionStore.snapshot?.spirit?.status else {
            return ErrorCopy.app(.networkUnavailable).message
        }
        let presence = RoomRules.displayedStatus(
            room: app.sessionStore.snapshot?.room?.status,
            spirit: spiritStatus
        )
        guard presence == .lost, !isRecallingLost else {
            return nil
        }
        guard !app.isOffline, let activeAccountUserID = app.activeAccountUserID else {
            return ErrorCopy.app(.networkUnavailable).message
        }

        isRecallingLost = true
        defer { isRecallingLost = false }
        do {
            let clientIDs = P16P20ClientIDStore(localStore: localStore)
            let clientID = try await clientIDs.clientID(
                for: P16P20ClientIDStore.recallKey,
                accountUserID: activeAccountUserID
            )
            let patch = try await recallService.recallWithFood(clientID: clientID)
            try await clientIDs.forget(key: P16P20ClientIDStore.recallKey, accountUserID: activeAccountUserID)
            applyAuthoritativePatch(patch)
            return nil
        } catch {
            let appError = error as? AppError ?? .unknown(requestID: "")
            return ErrorCopy.app(appError).message
        }
    }

    func refreshRoomIfReady() async {
        let app = host
        guard app.phase == .ready, usesRemoteAPI, app.sessionStore.snapshot != nil else {
            return
        }
        await refreshAuthoritativeSnapshotIfRemote()
    }

    func refreshSnapshotVersionForSettings() async throws -> Int {
        let app = host
        try await refreshAuthoritativeSnapshot()
        app.isOffline = false
        app.isShowingCachedSnapshot = false
        app.lastSuccessfulBootstrapAt = Date()
        return app.sessionStore.snapshot?.snapshotVersion ?? 0
    }

    func refreshAuthoritativeSnapshotIfRemote() async {
        let app = host
        guard usesRemoteAPI, app.sessionStore.snapshot != nil else { return }

        do {
            try await refreshAuthoritativeSnapshot()
            app.isOffline = false
            app.isShowingCachedSnapshot = false
            app.lastSuccessfulBootstrapAt = Date()
        } catch let error as AppError {
            if app.sessionStore.snapshot != nil {
                app.isOffline = true
            }
            KelinLog.onboarding.error(
                "bootstrap_refresh_failed error_code=\(error.diagnosticCode) offline_cache=\(app.sessionStore.snapshot != nil)"
            )
        } catch {
            if app.sessionStore.snapshot != nil {
                app.isOffline = true
            }
            KelinLog.onboarding.error(
                "bootstrap_refresh_failed error_code=UNKNOWN offline_cache=\(app.sessionStore.snapshot != nil)"
            )
        }
    }

    private var host: AppState {
        guard let app else {
            preconditionFailure("SpiritSession used before attach")
        }
        return app
    }

    private func applyAuthoritativePatch(_ patch: SessionPatch) {
        let app = host
        do {
            try app.sessionStore.apply(patch)
            if patch.clearsAllMemories, let activeAccountUserID = app.activeAccountUserID {
                let accountUserID = activeAccountUserID
                Task { try? await self.localStore.clearMemories(accountUserID: accountUserID) }
            }
        } catch let error as SessionStoreError {
            KelinLog.onboarding.error(
                "authoritative_patch_rejected error=\(String(describing: error))"
            )
            if app.sessionStore.needsBootstrapRefresh {
                Task { await self.refreshAuthoritativeSnapshotIfRemote() }
            }
        } catch {
            KelinLog.onboarding.error("authoritative_patch_rejected error_code=UNKNOWN")
        }
    }

    func reloadSnapshotFromServer() async -> Bool {
        let app = host
        guard usesRemoteAPI else { return false }
        let generation = app.launchGeneration
        let accountUserID = app.activeAccountUserID
        do {
            let freshSnapshot = try await bootstrapCoordinator.fetch(using: bootstrapService)
            guard app.isCurrentLaunch(generation), app.activeAccountUserID == accountUserID else {
                return false
            }
            app.sessionStore.replace(with: freshSnapshot)
            if let accountUserID {
                try await app.persistSnapshot(freshSnapshot, accountUserID: accountUserID)
            }
            app.isOffline = false
            app.isShowingCachedSnapshot = false
            app.lastSuccessfulBootstrapAt = Date()
            return true
        } catch {
            if app.sessionStore.snapshot != nil {
                app.isOffline = true
            }
            return false
        }
    }

    func refreshAuthoritativeSnapshot() async throws {
        let app = host
        let generation = app.launchGeneration
        let accountUserID = app.activeAccountUserID
        let cachedSnapshot = app.sessionStore.snapshot
        let freshSnapshot = try await bootstrapCoordinator.fetch(using: bootstrapService)
        guard app.isCurrentLaunch(generation), app.activeAccountUserID == accountUserID else { return }
        let mergedSnapshot = app.mergeBootstrapSnapshots(cached: cachedSnapshot, fresh: freshSnapshot)
        app.sessionStore.replace(with: mergedSnapshot)

        if let accountUserID {
            try await app.persistSnapshot(mergedSnapshot, accountUserID: accountUserID)
        }
    }
}
