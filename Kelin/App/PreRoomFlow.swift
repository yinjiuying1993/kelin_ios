import Foundation

/// 还没进房间：协议、选蛋、创建精灵，以及初识阶段留在本地的草稿。
@MainActor
final class PreRoomFlow {
    private weak var app: AppState?

    private let localStore: LocalStore
    private let agreementGate: any AgreementGateServiceProtocol
    private let hatchService: any HatchServiceProtocol

    init(
        localStore: LocalStore,
        agreementGate: any AgreementGateServiceProtocol,
        hatchService: any HatchServiceProtocol
    ) {
        self.localStore = localStore
        self.agreementGate = agreementGate
        self.hatchService = hatchService
    }

    func attach(_ app: AppState) {
        self.app = app
    }

    func resetDrafts() {
        let app = host
        app.onboardingMessages = []
        app.pendingConsents = nil
        app.pendingSpiritClientID = nil
        app.pendingOnboardingClientMessageID = nil
        app.pendingOnboardingChatContent = nil
        app.pendingOnboardingCompleteClientID = nil
    }

    func clearAgreementError() {
        host.agreementError = nil
    }

    func submitAgreement(
        aiDisclosureAccepted: Bool,
        hasViewedUserTerms: Bool,
        hasViewedDataNotice: Bool
    ) async {
        let app = host
        guard aiDisclosureAccepted, !app.isSubmittingAgreement else {
            return
        }

        app.agreementError = nil
        app.isSubmittingAgreement = true
        defer { app.isSubmittingAgreement = false }

        let consents = CreateSpiritConsents(
            aiDisclosure: .init(
                documentVersion: ConsentDocuments.currentVersion,
                explicitlyAccepted: true
            ),
            dataNotice: .init(
                documentVersion: ConsentDocuments.currentVersion,
                displayed: hasViewedDataNotice
            ),
            userTerms: .init(
                documentVersion: ConsentDocuments.currentVersion,
                displayed: hasViewedUserTerms
            )
        )

        do {
            try await agreementGate.acknowledgeAgreement(consents: consents)
            app.pendingConsents = consents
            app.phase = .needsEggSelection
            KelinLog.onboarding.info("agreement_ok phase=\(app.phase.diagnosticName)")
        } catch let error as AppError {
            app.agreementError = error
            logOnboardingError("agreement_failed", error)
        } catch {
            app.agreementError = .unknown(requestID: "")
            logOnboardingError("agreement_failed", app.agreementError!)
        }
    }

    func clearHatchError() {
        host.hatchError = nil
    }

    func returnToAgreement() {
        let app = host
        app.hatchError = nil
        app.phase = .needsAgreement
    }

    func returnToEggSelection() {
        let app = host
        app.onboardingChatError = nil
        app.phase = .needsEggSelection
    }

    func clearOnboardingChatError() {
        host.onboardingChatError = nil
    }

    var lastOnboardingDraft: String? {
        host.pendingOnboardingChatContent
    }

    func retryOnboardingChat() async {
        let app = host
        guard let content = app.pendingOnboardingChatContent, !content.isEmpty else {
            return
        }
        let retryClient = app.pendingOnboardingClientMessageID.map(KelinLog.shortID) ?? "nil"
        KelinLog.onboarding.info("chat_retry client=\(retryClient)")
        app.onboardingChatError = nil
        await sendOnboardingMessage(content: content)
    }

    func clearOnboardingCompleteError() {
        host.onboardingCompleteError = nil
    }

    func retryOnboardingComplete() {}

    func sendOnboardingMessage(content: String) async {
        _ = content
    }

    func createSpirit(selectedOption: EggSelectionOption) async {
        let app = host
        guard let consents = app.pendingConsents, !app.isSubmittingHatch else {
            return
        }

        guard
            consents.aiDisclosure.explicitlyAccepted,
            consents.dataNotice.displayed,
            consents.userTerms.displayed
        else {
            app.hatchError = .invalidInput(craftFieldKey: nil)
            KelinLog.onboarding.error("create_spirit_failed error_code=INVALID_INPUT details_keys=consents.displayed")
            return
        }

        app.hatchError = nil
        app.isSubmittingHatch = true
        defer { app.isSubmittingHatch = false }

        if app.pendingSpiritClientID == nil {
            app.pendingSpiritClientID = UUID()
        }
        await persistStableIDsIfPossible()

        let request = CreateSpiritRequest(
            clientID: app.pendingSpiritClientID!,
            egg: selectedOption.eggType,
            name: HatchDefaults.placeholderSpiritName,
            consents: consents
        )

        do {
            let result = try await hatchService.createSpirit(request)
            try await applyCreateSpiritResult(result)
            await app.spiritSession.refreshAuthoritativeSnapshotIfRemote()
            app.pendingSpiritClientID = nil
            app.onboardingMessages = []
            await persistStableIDsIfPossible()
            if let activeAccountUserID = app.activeAccountUserID {
                try await clearOnboardingConversationCache(accountUserID: activeAccountUserID)
            }
            if let snapshot = app.sessionStore.snapshot {
                app.phase = app.resolvePhase(from: snapshot)
            }
            KelinLog.onboarding.info(
                "create_spirit_ok client=\(KelinLog.shortID(request.clientID)) egg=\(request.egg.rawValue) spirit=\(KelinLog.shortID(result.spirit.id)) version=\(result.spirit.version) snapshot=\(result.snapshotVersion) phase=\(app.phase.diagnosticName)"
            )
        } catch let error as AppError {
            if await recoverFromAuthoritativeError(error) {
                return
            }
            app.hatchError = error
            logOnboardingError("create_spirit_failed", error)
        } catch {
            app.hatchError = .unknown(requestID: "")
            logOnboardingError("create_spirit_failed", app.hatchError!)
        }
    }

    func restoreOnboardingConversationIfNeeded(
        for accountUserID: UUID,
        snapshot: BootstrapSnapshot
    ) async throws {
        let app = host
        guard snapshot.spirit != nil, snapshot.onboarding.completedAt == nil else {
            app.onboardingMessages = []
            return
        }

        app.onboardingMessages = try await loadOnboardingMessages(accountUserID: accountUserID)
    }

    func clearOnboardingConversationCache(accountUserID: UUID) async throws {
        try await localStore.deleteDraft(
            id: OnboardingConversationDraftID.make(accountUserID: accountUserID),
            accountUserID: accountUserID
        )
    }

    func restoreStableIDs(for accountUserID: UUID, snapshot: BootstrapSnapshot) async {
        let app = host
        let stored = try? await loadStableIDs(accountUserID: accountUserID)

        if snapshot.spirit == nil {
            app.pendingSpiritClientID = stored?.spiritClientID
        } else {
            app.pendingSpiritClientID = nil
        }

        if snapshot.spirit != nil, snapshot.onboarding.completedAt == nil {
            app.pendingOnboardingClientMessageID = stored?.chatClientMessageID
            app.pendingOnboardingChatContent = stored?.chatContent
            app.pendingOnboardingCompleteClientID = stored?.completeClientID
        } else {
            app.pendingOnboardingClientMessageID = nil
            app.pendingOnboardingChatContent = nil
            app.pendingOnboardingCompleteClientID = nil
        }
    }

    private var host: AppState {
        guard let app else {
            preconditionFailure("PreRoomFlow used before attach")
        }
        return app
    }

    private func applyCreateSpiritResult(_ result: CreateSpiritResult) async throws {
        let app = host
        guard let base = app.sessionStore.snapshot else {
            throw AppError.decoding
        }

        let snapshot = BootstrapSnapshot(
            schemaVersion: base.schemaVersion,
            snapshotVersion: result.snapshotVersion,
            apiVersion: base.apiVersion,
            spirit: result.spirit,
            room: result.room ?? base.room,
            onboarding: result.onboarding,
            latestMemories: base.latestMemories,
            unreadPostcards: base.unreadPostcards,
            quotas: base.quotas,
            featureFlags: base.featureFlags,
            serverTime: base.serverTime
        )

        app.sessionStore.replace(with: snapshot)

        if let activeAccountUserID = app.activeAccountUserID {
            try await app.persistSnapshot(snapshot, accountUserID: activeAccountUserID)
        }
    }

    private func loadOnboardingMessages(accountUserID: UUID) async throws -> [OnboardingMessage] {
        let draftID = OnboardingConversationDraftID.make(accountUserID: accountUserID)
        let drafts = try await localStore.fetchDrafts(accountUserID: accountUserID)
        guard let draft = drafts.first(where: { $0.id == draftID && $0.kind == .onboardingConversation }) else {
            return []
        }
        return try OnboardingConversationCodec.decode(draft.payloadData)
    }

    private func shouldRecoverFromAuthoritativeError(_ error: AppError) -> Bool {
        switch error {
        case .conflict, .idempotencyConflict, .unknown:
            true
        default:
            false
        }
    }

    private func recoverFromAuthoritativeError(_ error: AppError) async -> Bool {
        let app = host
        guard shouldRecoverFromAuthoritativeError(error) else {
            return false
        }

        do {
            try await app.spiritSession.refreshAuthoritativeSnapshot()
        } catch {
            return false
        }

        guard let snapshot = app.sessionStore.snapshot else {
            return false
        }

        let next = app.resolvePhase(from: snapshot)
        switch next {
        case .needsAgreement:
            return false
        default:
            break
        }

        if snapshot.spirit != nil {
            app.pendingSpiritClientID = nil
        }
        if snapshot.onboarding.completedAt != nil {
            app.pendingOnboardingClientMessageID = nil
            app.pendingOnboardingChatContent = nil
            app.pendingOnboardingCompleteClientID = nil
        }

        app.hatchError = nil
        app.onboardingChatError = nil
        app.onboardingCompleteError = nil
        app.phase = next
        await persistStableIDsIfPossible()
        KelinLog.onboarding.info(
            "authoritative_recover error_code=\(error.diagnosticCode) \(KelinLog.snapshotSummary(snapshot)) phase=\(app.phase.diagnosticName)"
        )
        return true
    }

    private func persistStableIDsIfPossible() async {
        let app = host
        guard let activeAccountUserID = app.activeAccountUserID else { return }

        let ids = OnboardingStableIDs(
            spiritClientID: app.pendingSpiritClientID,
            chatClientMessageID: app.pendingOnboardingClientMessageID,
            chatContent: app.pendingOnboardingChatContent,
            completeClientID: app.pendingOnboardingCompleteClientID
        )

        do {
            try await persistStableIDs(ids, accountUserID: activeAccountUserID)
        } catch {
            KelinLog.onboarding.error("stable_ids_persist_failed")
        }
    }

    private func persistStableIDs(_ ids: OnboardingStableIDs, accountUserID: UUID) async throws {
        let existing = try await loadStableIDsDraft(accountUserID: accountUserID)
        let record = DraftRecord(
            id: existing?.id ?? OnboardingStableIDsDraftID.make(accountUserID: accountUserID),
            accountUserID: accountUserID,
            kind: .onboardingStableIDs,
            payloadData: try OnboardingStableIDsCodec.encode(ids),
            updatedAt: Date()
        )
        try await localStore.upsertDraft(record)
    }

    private func loadStableIDs(accountUserID: UUID) async throws -> OnboardingStableIDs? {
        guard let draft = try await loadStableIDsDraft(accountUserID: accountUserID) else {
            return nil
        }
        return try OnboardingStableIDsCodec.decode(draft.payloadData)
    }

    private func loadStableIDsDraft(accountUserID: UUID) async throws -> DraftRecord? {
        let drafts = try await localStore.fetchDrafts(accountUserID: accountUserID)
        return drafts.first(where: { $0.kind == .onboardingStableIDs })
    }

    private func logOnboardingError(_ event: String, _ error: AppError) {
        if let requestID = error.diagnosticRequestID {
            KelinLog.onboarding.error(
                "\(event) error_code=\(error.diagnosticCode) request_id=\(requestID)"
            )
        } else {
            KelinLog.onboarding.error(
                "\(event) error_code=\(error.diagnosticCode)"
            )
        }
    }
}
