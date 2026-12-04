import Foundation

@MainActor
@Observable
final class AppState {
    let sessionStore: SessionStore
    let spiritSession: SpiritSession
    let preRoom: PreRoomFlow

    var phase: AppPhase = .launching
    var isOffline = false
    var isShowingCachedSnapshot = false
    var lastSuccessfulBootstrapAt: Date?
    var lastKnownFriendCount = 0
    private(set) var chatGapFillGeneration = 0
    private(set) var spiritChatAckToken = 0
    private(set) var spiritChatAcks: [SpiritChatAck] = []
    private(set) var spiritChatListToken = 0
    private(set) var spiritChatListItems: [SpiritChatListItem] = []
    private(set) var spiritChatReadToken = 0
    private(set) var spiritChatReadUpdates: [SpiritChatThreadReadUpdate] = []
    private(set) var spiritChatVisibilityToken = 0
    private(set) var spiritChatVisibility: [SpiritChatVisibilityEvent] = []
    private(set) var spiritChatProfileToken = 0
    private(set) var spiritChatProfiles: [SpiritChatProfileUpdate] = []
    private(set) var spiritChatIncomingToken = 0
    private(set) var spiritChatIncoming: [SpiritChatIncomingMessage] = []
    var pendingConsents: CreateSpiritConsents?
    var agreementError: AppError?
    var isSubmittingAgreement = false
    var hatchError: AppError?
    var isSubmittingHatch = false
    var onboardingMessages: [OnboardingMessage] = []
    var isSendingOnboardingMessage = false
    var onboardingChatError: AppError?
    var onboardingChatServiceUsesStub = false
    var isHatching = false
    var onboardingCompleteError: AppError?
    var isCompletingOnboarding = false
    let usesRemoteAPI: Bool
    let spiritChatService: (any SpiritChatRemoteService)?
    let wizardService: any WizardRemoteService
    let feedbackService: any FeedbackServiceProtocol
    let apiBaseURL: URL?
    private let healthLiveProbe: (@Sendable () async throws -> String)?

    /// 传艺 / 问艺 V3 能力是否可用（bootstrap 中已有精灵）。
    var hasSpiritForV3: Bool {
        V3SpiritGateRules.hasSpirit(snapshot: sessionStore.snapshot)
    }

    private let auth: any AuthServiceProtocol
    private let localStore: LocalStore
    private let bootstrapService: any BootstrapServiceProtocol
    private let bootstrapCoordinator: BootstrapCoordinator
    private let syncCoordinator: SyncCoordinator?

    private var launchTask: Task<Void, Never>?
    private var transientNetworkRetryTask: Task<Void, Never>?
    private var transientLocalNetworkRetryCount = 0
    private var spiritChatConnection: SpiritChatConnection?
    private var unsentSpiritChats: [SpiritChatPendingSend] = []
    private var unsentClears: [SpiritChatPendingClear] = []
    private var visibleReadThreadID: UUID?
    var launchGeneration = 0
    var activeAccountUserID: UUID?
    var pendingSpiritClientID: UUID?
    var pendingOnboardingClientMessageID: UUID?
    var pendingOnboardingChatContent: String?
    var pendingOnboardingCompleteClientID: UUID?

    init(
        auth: any AuthServiceProtocol,
        localStore: LocalStore,
        bootstrapService: any BootstrapServiceProtocol,
        agreementGate: any AgreementGateServiceProtocol = MockAgreementGateService(),
        hatchService: any HatchServiceProtocol = MockHatchService(),
        chatService: any ChatServiceProtocol = MockChatService(),
        messagesService: any MessagesServiceProtocol = MockMessagesService(),
        memoryService: any MemoryServiceProtocol = MockMemoryService(),
        craftService: any CraftServiceProtocol = MockCraftService(),
        askService: any AskServiceProtocol = MockAskService(),
        speechService: any SpeechServiceProtocol = MockSpeechService(),
        socialService: any SocialServiceProtocol = MockSocialService(),
        visitCardService: any VisitCardServiceProtocol = MockVisitCardService(),
        settingsService: any SettingsServiceProtocol = MockSettingsService(),
        recallService: any RecallServiceProtocol = MockRecallService(),
        ownSpiritService: (any OwnSpiritRemoteService)? = nil,
        spiritChatService: (any SpiritChatRemoteService)? = nil,
        wizardService: any WizardRemoteService = MockWizardService(),
        feedbackService: any FeedbackServiceProtocol = MockFeedbackService(),
        sessionStore: SessionStore = SessionStore(),
        bootstrapCoordinator: BootstrapCoordinator = BootstrapCoordinator(),
        syncCoordinator: SyncCoordinator? = nil,
        usesRemoteAPI: Bool = false,
        apiBaseURL: URL? = nil,
        healthLiveProbe: (@Sendable () async throws -> String)? = nil
    ) {
        self.spiritSession = SpiritSession(
            localStore: localStore,
            bootstrapService: bootstrapService,
            chatService: chatService,
            messagesService: messagesService,
            memoryService: memoryService,
            craftService: craftService,
            askService: askService,
            speechService: speechService,
            socialService: socialService,
            visitCardService: visitCardService,
            settingsService: settingsService,
            recallService: recallService,
            ownSpiritService: ownSpiritService,
            bootstrapCoordinator: bootstrapCoordinator,
            syncCoordinator: syncCoordinator,
            usesRemoteAPI: usesRemoteAPI,
            apiBaseURL: apiBaseURL
        )
        self.preRoom = PreRoomFlow(
            localStore: localStore,
            agreementGate: agreementGate,
            hatchService: hatchService
        )
        self.auth = auth
        self.localStore = localStore
        self.bootstrapService = bootstrapService
        self.sessionStore = sessionStore
        self.bootstrapCoordinator = bootstrapCoordinator
        self.syncCoordinator = syncCoordinator
        self.usesRemoteAPI = usesRemoteAPI
        self.spiritChatService = spiritChatService
        self.wizardService = wizardService
        self.feedbackService = feedbackService
        self.apiBaseURL = apiBaseURL
        self.healthLiveProbe = healthLiveProbe
        self.spiritSession.attach(self)
        self.preRoom.attach(self)
    }

    func makeSettingsViewModel() -> SettingsViewModel {
        spiritSession.makeSettingsViewModel()
    }

    func makeFeedbackViewModel() -> FeedbackViewModel {
        FeedbackViewModel(
            service: feedbackService,
            clientIDs: P16P20ClientIDStore(localStore: localStore),
            accountUserID: activeAccountUserID
        )
    }

    func makeSocialViewModel() -> SocialViewModel {
        spiritSession.makeSocialViewModel()
    }

    func makeRoomViewModel(spirit: Spirit, room: RoomSnapshot?) -> RoomViewModel {
        spiritSession.makeRoomViewModel(spirit: spirit, room: room)
    }

    func makeCraftViewModel() -> CraftViewModel {
        spiritSession.makeCraftViewModel()
    }

    func makeTeachSkillViewModel() -> TeachSkillViewModel {
        spiritSession.makeTeachSkillViewModel()
    }

    func makeCraftSkillDetailViewModel(
        craftID: String,
        prefetched: CraftSkillDetailContent?
    ) -> CraftSkillDetailViewModel {
        spiritSession.makeCraftSkillDetailViewModel(craftID: craftID, prefetched: prefetched)
    }

    func makeCraftSelfTestViewModel(context: CraftSelfTestContext) -> CraftSelfTestViewModel {
        spiritSession.makeCraftSelfTestViewModel(context: context)
    }

    func makeCraftRedeemViewModel(fallbackTreasury: CraftTreasury) -> CraftRedeemViewModel {
        spiritSession.makeCraftRedeemViewModel(fallbackTreasury: fallbackTreasury)
    }

    func makeAskMatchingViewModel(questionText: String) -> AskMatchingViewModel {
        spiritSession.makeAskMatchingViewModel(questionText: questionText)
    }

    func makeAskViewModel() -> AskViewModel {
        spiritSession.makeAskViewModel()
    }

    func makeAskAllQuestionsViewModel() -> AskAllQuestionsViewModel {
        spiritSession.makeAskAllQuestionsViewModel()
    }

    func makeAskQuestionDetailViewModel(questionID: String) -> AskQuestionDetailViewModel {
        spiritSession.makeAskQuestionDetailViewModel(questionID: questionID)
    }

    func makeAskAnswerViewModel(initialContent: AskAnswerContent) -> AskAnswerViewModel {
        spiritSession.makeAskAnswerViewModel(initialContent: initialContent)
    }

    func makeAskReviewViewModel(questionID: String) -> AskReviewViewModel {
        spiritSession.makeAskReviewViewModel(questionID: questionID)
    }

    func makeAskSpiritDetailViewModel(spiritID: String) -> AskSpiritDetailViewModel {
        spiritSession.makeAskSpiritDetailViewModel(spiritID: spiritID)
    }

    func makeOwnSpiritViewModel(spirit: Spirit) -> OwnSpiritViewModel {
        spiritSession.makeOwnSpiritViewModel(spirit: spirit)
    }

    func makeMemoryViewModel() -> MemoryViewModel {
        spiritSession.makeMemoryViewModel()
    }

    func makeChatViewModel() -> ChatViewModel? {
        spiritSession.makeChatViewModel()
    }

    func submitLostFoodRecall() async -> String? {
        await spiritSession.submitLostFoodRecall()
    }

    func failBeforeLaunch(_ error: AppError) {
        KelinLog.launch.error("fail_before_launch error_code=\(error.diagnosticCode)")
        phase = .recoverableError(error)
    }

    func discardLocalCacheAndReload() async {
        KelinLog.launch.info(
            "discard_cache user=\(self.activeAccountUserID.map(KelinLog.shortID) ?? "nil")"
        )
        if let activeAccountUserID {
            try? await localStore.clearAccount(accountUserID: activeAccountUserID)
            try? await preRoom.clearOnboardingConversationCache(accountUserID: activeAccountUserID)
        }

        clearAccountScopedMemory()
        isOffline = false
        isShowingCachedSnapshot = false
        lastSuccessfulBootstrapAt = nil
        beginLaunch()
    }

    func handleAccountDeleted() async {
        KelinLog.launch.info("account_deleted_clear_local")
        try? await localStore.clearAccounts(except: nil)
        clearAccountScopedMemory()
        try? await auth.signOut()
        isOffline = false
        isShowingCachedSnapshot = false
        lastSuccessfulBootstrapAt = nil
        lastKnownFriendCount = 0
        beginLaunch()
    }

    func refreshRoomIfReady(now: Date = Date()) async {
        _ = now
        await spiritSession.refreshRoomIfReady()
    }

    func beginLaunch() {
        transientNetworkRetryTask?.cancel()
        transientNetworkRetryTask = nil
        transientLocalNetworkRetryCount = 0
        unsentSpiritChats.removeAll()
        unsentClears.removeAll()
        visibleReadThreadID = nil
        spiritChatAcks.removeAll()
        spiritChatListItems.removeAll()
        spiritChatReadUpdates.removeAll()
        spiritChatVisibility.removeAll()
        spiritChatProfiles.removeAll()
        spiritChatIncoming.removeAll()
        spiritChatAckToken = 0
        spiritChatListToken = 0
        spiritChatReadToken = 0
        spiritChatVisibilityToken = 0
        spiritChatProfileToken = 0
        spiritChatIncomingToken = 0
        spiritChatConnection?.stop(clearPending: true)
        startLaunch()
    }

    private func startLaunch() {
        launchGeneration &+= 1
        let generation = launchGeneration
        launchTask?.cancel()
        launchTask = Task { [weak self] in
            await self?.performLaunch(generation: generation)
        }
    }

    func syncSpiritChatConnection() {
        guard usesRemoteAPI, phase == .ready, hasSpiritForV3, let apiBaseURL else {
            spiritChatConnection?.stop()
            return
        }
        if spiritChatConnection == nil {
            spiritChatConnection = SpiritChatConnection(
                tokenProvider: { [weak self] in
                    guard let self else { throw CancellationError() }
                    return try await self.auth.currentAccessToken()
                },
                refreshSession: { [weak self] in
                    guard let self else { throw CancellationError() }
                    _ = try await self.auth.refreshSession()
                },
                onGapFill: { [weak self] in
                    self?.chatGapFillGeneration += 1
                },
                onEvent: { [weak self] text in
                    self?.handleSpiritChatFrame(text)
                }
            )
        }
        spiritChatConnection?.start(baseURL: apiBaseURL)
        flushUnsentSpiritChats()
        flushUnsentClears()
        if let visibleReadThreadID {
            spiritChatConnection?.showThread(visibleReadThreadID)
        }
    }

    func markSpiritChatRead(threadID: UUID) {
        visibleReadThreadID = threadID
        spiritChatConnection?.showThread(threadID)
    }

    func endSpiritChatRead() {
        visibleReadThreadID = nil
        spiritChatConnection?.hideThread()
    }

    func clearSpiritChat(threadID: UUID) {
        guard SpiritChatClearRules.pending(threadID: threadID, confirmed: true) != nil else { return }
        if let spiritChatConnection {
            spiritChatConnection.enqueueClear(threadID: threadID)
        } else if !unsentClears.contains(where: { $0.threadID == threadID }) {
            unsentClears.append(SpiritChatPendingClear(clientID: UUID(), threadID: threadID))
        }
    }

    func enqueueSpiritChat(_ send: SpiritChatPendingSend) {
        guard SpiritChatSendRules.frame(for: send) != nil else { return }
        if let spiritChatConnection {
            spiritChatConnection.enqueue(send)
        } else if !unsentSpiritChats.contains(where: { $0.clientID == send.clientID }) {
            unsentSpiritChats.append(send)
        }
    }

    private func flushUnsentSpiritChats() {
        let pending = unsentSpiritChats
        unsentSpiritChats.removeAll()
        for send in pending {
            spiritChatConnection?.enqueue(send)
        }
    }

    private func flushUnsentClears() {
        let pending = unsentClears
        unsentClears.removeAll()
        for clear in pending {
            spiritChatConnection?.enqueueClear(clear)
        }
    }

    private func handleSpiritChatFrame(_ text: String) {
        if let ack = SpiritChatSendRules.ack(from: text) {
            spiritChatAcks.append(ack)
            spiritChatAckToken += 1
            if case let .delivered(delivery) = ack, let item = SpiritChatSendRules.listItem(from: delivery) {
                spiritChatListItems.append(item)
                spiritChatListToken += 1
            }
        }
        if let update = SpiritChatReadRules.update(from: text) {
            spiritChatReadUpdates.append(update)
            spiritChatReadToken += 1
        }
        if let visibility = SpiritChatClearRules.visibility(from: text) {
            if case let .hidden(threadID) = visibility {
                spiritChatConnection?.finishClear(threadID: threadID)
            }
            spiritChatVisibility.append(visibility)
            spiritChatVisibilityToken += 1
        }
        if let profile = SpiritChatProfileRules.update(from: text) {
            spiritChatProfiles.append(profile)
            spiritChatProfileToken += 1
        }
        if let incoming = SpiritChatIncomingRules.created(from: text) {
            spiritChatIncoming.append(incoming)
            spiritChatIncomingToken += 1
        }
    }

    func resumeSpiritChatIfNeeded() {
        spiritChatConnection?.resumeIfSuspended()
        syncSpiritChatConnection()
    }

    func retryFromError() {
        beginLaunch()
    }

    func clearAgreementError() {
        preRoom.clearAgreementError()
    }

    func submitAgreement(
        aiDisclosureAccepted: Bool,
        hasViewedUserTerms: Bool,
        hasViewedDataNotice: Bool
    ) async {
        await preRoom.submitAgreement(
            aiDisclosureAccepted: aiDisclosureAccepted,
            hasViewedUserTerms: hasViewedUserTerms,
            hasViewedDataNotice: hasViewedDataNotice
        )
    }

    func clearHatchError() {
        preRoom.clearHatchError()
    }

    func returnToAgreement() {
        preRoom.returnToAgreement()
    }

    func returnToEggSelection() {
        preRoom.returnToEggSelection()
    }

    func clearOnboardingChatError() {
        preRoom.clearOnboardingChatError()
    }

    var lastOnboardingDraft: String? {
        preRoom.lastOnboardingDraft
    }

    func retryOnboardingChat() async {
        await preRoom.retryOnboardingChat()
    }

    func clearOnboardingCompleteError() {
        preRoom.clearOnboardingCompleteError()
    }

    func retryOnboardingComplete() {
        preRoom.retryOnboardingComplete()
    }

    func sendOnboardingMessage(content: String) async {
        await preRoom.sendOnboardingMessage(content: content)
    }

    func createSpirit(selectedOption: EggSelectionOption) async {
        await preRoom.createSpirit(selectedOption: selectedOption)
    }

    private func performLaunch(generation: Int) async {
        guard isCurrentLaunch(generation) else { return }
        isOffline = false
        KelinLog.launch.info(
            "begin remote_api=\(self.usesRemoteAPI) base=\(self.apiBaseURL?.absoluteString ?? "nil")"
        )

        do {
            try Task.checkCancellation()
            guard isCurrentLaunch(generation) else { return }
            let presentedCache = await presentCachedRoomIfPossible(generation: generation)
            if !presentedCache {
                isShowingCachedSnapshot = false
                activeAccountUserID = nil
                phase = .launching
            }
            if usesRemoteAPI, let apiBaseURL {
                let decision = await LocalNetworkAccess.waitForDecision(baseURL: apiBaseURL)
                guard isCurrentLaunch(generation) else { return }
                if decision == .denied {
                    KelinLog.launch.error("local_network_denied")
                    handleLaunchFailure(.networkUnavailable)
                    return
                }
            }
            await probeHealthLiveIfNeeded()
            guard isCurrentLaunch(generation) else { return }

            let restored = try await auth.restoreSession()
            guard isCurrentLaunch(generation) else { return }

            let session: AuthSession
            if let restored {
                session = restored
                if sessionStore.snapshot?.spirit?.userID != restored.userID {
                    clearAccountScopedMemory()
                    isShowingCachedSnapshot = false
                    phase = .launching
                }
                try await localStore.clearAccounts(except: restored.userID)
            } else {
                clearAccountScopedMemory()
                try await localStore.clearAccounts(except: nil)
                isShowingCachedSnapshot = false
                try Task.checkCancellation()
                phase = .signingInAnonymously
                KelinLog.auth.info("sign_in_required")
                session = try await auth.signInAnonymously()
                guard isCurrentLaunch(generation) else { return }
            }

            activeAccountUserID = session.userID
            KelinLog.launch.info(
                "session_ready user=\(KelinLog.shortID(session.userID))"
            )

            let hadCachedSnapshot = try await loadCachedSnapshot(
                for: session.userID,
                generation: generation
            )
            guard isCurrentLaunch(generation) else { return }

            if !hadCachedSnapshot {
                sessionStore.clear()
                phase = .requestingBootstrap
            }

            if let syncCoordinator {
                await syncCoordinator.setAccountUserID(session.userID)
                guard isCurrentLaunch(generation) else { return }
                Task {
                    await syncCoordinator.resumePendingOperations()
                }
            }

            let cachedSnapshot = sessionStore.snapshot
            let freshSnapshot = try await bootstrapCoordinator.fetch(using: bootstrapService)
            guard isCurrentLaunch(generation) else { return }
            let mergedSnapshot = mergeBootstrapSnapshots(cached: cachedSnapshot, fresh: freshSnapshot)
            try await persistSnapshot(mergedSnapshot, accountUserID: session.userID)
            guard isCurrentLaunch(generation) else {
                if activeAccountUserID != session.userID {
                    try? await localStore.clearAccount(accountUserID: session.userID)
                }
                return
            }
            sessionStore.replace(with: mergedSnapshot)
            try await preRoom.restoreOnboardingConversationIfNeeded(for: session.userID, snapshot: mergedSnapshot)
            guard isCurrentLaunch(generation) else { return }

            isShowingCachedSnapshot = false
            isOffline = false
            lastSuccessfulBootstrapAt = Date()
            phase = resolvePhase(from: mergedSnapshot)
            syncSpiritChatConnection()
            KelinLog.launch.info(
                "bootstrap_ok \(KelinLog.snapshotSummary(mergedSnapshot)) phase=\(self.phase.diagnosticName)"
            )
            await preRoom.restoreStableIDs(for: session.userID, snapshot: mergedSnapshot)
            guard isCurrentLaunch(generation) else { return }
        } catch is CancellationError {
            return
        } catch let error as AppError {
            guard isCurrentLaunch(generation) else { return }
            handleLaunchFailure(error)
        } catch {
            guard isCurrentLaunch(generation) else { return }
            handleLaunchFailure(.unknown(requestID: ""))
        }
    }

    private func clearAccountScopedMemory() {
        sessionStore.clear()
        preRoom.resetDrafts()
    }

    func isCurrentLaunch(_ generation: Int) -> Bool {
        generation == launchGeneration && !Task.isCancelled
    }

    /// 本地快照只留给失败回退和合并。首页状态要等这次查询返回，不能先用缓存画出来。
    private func presentCachedRoomIfPossible(generation: Int) async -> Bool {
        guard isCurrentLaunch(generation) else { return false }

        let record: CachedBootstrapRecord?
        do {
            record = try await localStore.fetchLatestBootstrap()
        } catch {
            KelinLog.launch.info("cache_preview_miss")
            return false
        }
        guard let record else { return false }

        let snapshot: BootstrapSnapshot
        do {
            snapshot = try BootstrapCacheCodec.decode(record.payloadData)
        } catch {
            KelinLog.launch.info("cache_decode_miss")
            return false
        }
        guard snapshot.spirit != nil, isCurrentLaunch(generation) else { return false }

        sessionStore.replace(with: snapshot)
        activeAccountUserID = record.accountUserID
        isShowingCachedSnapshot = true
        KelinLog.launch.info(
            "cache_loaded \(KelinLog.snapshotSummary(snapshot)) phase=\(self.phase.diagnosticName)"
        )
        return true
    }

    @discardableResult
    private func loadCachedSnapshot(for accountUserID: UUID, generation: Int) async throws -> Bool {
        guard let cached = try await localStore.fetchBootstrap(accountUserID: accountUserID) else {
            return false
        }

        guard isCurrentLaunch(generation), cached.accountUserID == accountUserID else {
            return false
        }

        let snapshot: BootstrapSnapshot
        do {
            snapshot = try BootstrapCacheCodec.decode(cached.payloadData)
        } catch {
            KelinLog.launch.info("cache_decode_miss")
            return false
        }
        guard snapshot.spirit != nil, isCurrentLaunch(generation) else {
            return false
        }
        sessionStore.replace(with: snapshot)
        isShowingCachedSnapshot = true
        KelinLog.launch.info(
            "cache_hit \(KelinLog.snapshotSummary(snapshot)) phase=\(self.phase.diagnosticName)"
        )
        return true
    }

    func persistSnapshot(_ snapshot: BootstrapSnapshot, accountUserID: UUID) async throws {
        let record = CachedBootstrapRecord(
            accountUserID: accountUserID,
            payloadData: try BootstrapCacheCodec.encode(snapshot),
            snapshotVersion: snapshot.snapshotVersion,
            updatedAt: snapshot.serverTime
        )
        try await localStore.upsertBootstrap(record)
    }

    private func handleLaunchFailure(_ error: AppError) {
        if sessionStore.snapshot != nil {
            isOffline = true
            if let snapshot = sessionStore.snapshot {
                phase = resolvePhase(from: snapshot)
                syncSpiritChatConnection()
            }
            KelinLog.launch.error(
                "launch_failed error_code=\(error.diagnosticCode) offline_cache=true phase=\(self.phase.diagnosticName)"
            )
            return
        }

        if error == .networkUnavailable,
           transientLocalNetworkRetryCount == 0,
           let apiBaseURL,
           LocalNetworkAccess.requiresPrompt(for: apiBaseURL) {
            transientLocalNetworkRetryCount = 1
            phase = .requestingBootstrap
            KelinLog.launch.info(
                "launch_transient_retry error_code=\(error.diagnosticCode) attempt=1"
            )
            transientNetworkRetryTask?.cancel()
            transientNetworkRetryTask = Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(700))
                guard !Task.isCancelled else { return }
                self?.startLaunch()
            }
            return
        }

        phase = .recoverableError(error)
        KelinLog.launch.error(
            "launch_failed error_code=\(error.diagnosticCode) offline_cache=false phase=\(self.phase.diagnosticName)"
        )
    }

    func resolvePhase(from snapshot: BootstrapSnapshot) -> AppPhase {
        if snapshot.spirit == nil {
            return .needsAgreement
        }

        return .ready
    }

    func mergeBootstrapSnapshots(
        cached: BootstrapSnapshot?,
        fresh: BootstrapSnapshot
    ) -> BootstrapSnapshot {
        guard let cached else {
            return fresh
        }
        guard fresh.snapshotVersion >= cached.snapshotVersion else {
            return cached
        }

        let onboarding: OnboardingState
        if cached.onboarding.required, cached.onboarding.completedAt == nil {
            onboarding = OnboardingState(
                required: fresh.onboarding.completedAt == nil,
                step: max(cached.onboarding.step, fresh.onboarding.step),
                totalSteps: max(cached.onboarding.totalSteps, fresh.onboarding.totalSteps),
                completedAt: fresh.onboarding.completedAt ?? cached.onboarding.completedAt
            )
        } else {
            onboarding = fresh.onboarding
        }

        return BootstrapSnapshot(
            schemaVersion: fresh.schemaVersion,
            snapshotVersion: fresh.snapshotVersion,
            apiVersion: fresh.apiVersion,
            spirit: fresh.spirit,
            room: fresh.room,
            onboarding: onboarding,
            latestMemories: fresh.latestMemories,
            unreadPostcards: fresh.unreadPostcards,
            quotas: fresh.quotas,
            featureFlags: fresh.featureFlags,
            serverTime: fresh.serverTime
        )
    }

    private func probeHealthLiveIfNeeded() async {
        guard let healthLiveProbe else { return }

        do {
            let status = try await healthLiveProbe()
            KelinLog.launch.debug("health_live status=\(status)")
        } catch let error as AppError {
            KelinLog.launch.error(
                "health_live error_code=\(error.diagnosticCode)"
            )
        } catch {
            KelinLog.launch.error("health_live error_code=NETWORK_UNAVAILABLE")
        }
    }

}
