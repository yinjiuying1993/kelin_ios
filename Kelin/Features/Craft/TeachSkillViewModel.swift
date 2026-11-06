import Foundation

@MainActor
@Observable
final class TeachSkillViewModel {
    var draft = TeachSkillDraft.empty
    private(set) var impartPhase = TeachSkillImpartPhase.idle
    private(set) var submitError: AppError?
    private(set) var highlightedField: TeachSkillField?

    private let craftService: any CraftServiceProtocol
    private let clientIDs: V3ClientIDStore
    private let accountUserID: () -> UUID?
    private let usesRemoteAPI: Bool
    private var isOffline: Bool

    init(
        craftService: any CraftServiceProtocol,
        clientIDs: V3ClientIDStore,
        accountUserID: @escaping () -> UUID?,
        usesRemoteAPI: Bool,
        isOffline: Bool
    ) {
        self.craftService = craftService
        self.clientIDs = clientIDs
        self.accountUserID = accountUserID
        self.usesRemoteAPI = usesRemoteAPI
        self.isOffline = isOffline
    }

    var submitErrorMessage: String? {
        submitError.map { ErrorCopy.app($0).message }
    }

    var usesRemoteSelfTest: Bool { usesRemoteAPI }

    func applyEnvironment(isOffline: Bool) {
        self.isOffline = isOffline
    }

    func submit(onSuccess: @escaping (CraftSkillDetailContent) -> Void) async {
        guard impartPhase == .idle else { return }
        submitError = nil
        highlightedField = nil

        if isOffline {
            submitError = .networkUnavailable
            return
        }

        impartPhase = .teaching

        do {
            let content: CraftSkillDetailContent
            if usesRemoteAPI {
                content = try await submitRemote()
            } else {
                content = try await submitMockFlow()
            }
            impartPhase = .completed
            try? await Task.sleep(for: .milliseconds(600))
            impartPhase = .idle
            onSuccess(content)
        } catch let error as AppError {
            impartPhase = .idle
            submitError = error
            if let field = TeachSkillFormHighlight.focusField(for: error) {
                highlightedField = field
            }
        } catch {
            impartPhase = .idle
            submitError = .unknown(requestID: "")
        }
    }

    private func submitRemote() async throws -> CraftSkillDetailContent {
        guard let accountUserID = accountUserID() else {
            throw AppError.unauthenticated
        }

        let payload = try TeachSkillWriteRules.normalizedPayload(from: draft)
        let clientID = try await clientIDs.clientID(
            for: V3ClientIDStore.craftCreateKey,
            accountUserID: accountUserID
        )

        var lastError: AppError = .unknown(requestID: "")
        for attempt in 1...4 {
            do {
                let detail = try await craftService.createSkill(
                    clientID: clientID,
                    title: payload.title,
                    keywords: payload.keywords,
                    description: payload.description,
                    referenceLinks: payload.referenceLinks
                )
                try? await clientIDs.forget(
                    key: V3ClientIDStore.craftCreateKey,
                    accountUserID: accountUserID
                )
                return detail
            } catch let error as AppError {
                lastError = error
                if error == .idempotencyInProgress, attempt < 4 {
                    try await Task.sleep(for: .milliseconds(450))
                    continue
                }
                throw error
            }
        }
        throw lastError
    }

    private func submitMockFlow() async throws -> CraftSkillDetailContent {
        let payload = try TeachSkillWriteRules.normalizedPayload(from: draft)
        try await Task.sleep(for: .milliseconds(900))
        await MainActor.run { impartPhase = .recordingKeywords }
        try await Task.sleep(for: .milliseconds(900))
        return try await craftService.createSkill(
            clientID: UUID(),
            title: payload.title,
            keywords: payload.keywords,
            description: payload.description,
            referenceLinks: payload.referenceLinks
        )
    }
}

enum TeachSkillField: Hashable {
    case title
    case keywords
    case detail
    case links
}

enum TeachSkillFormHighlight {
    static func focusField(for error: AppError) -> TeachSkillField? {
        CraftWriteInvalidField.from(appError: error)?.teachSkillFocusField
    }
}

private extension CraftWriteInvalidField {
    var teachSkillFocusField: TeachSkillField? {
        switch self {
        case .title:
            .title
        case .keywords:
            .keywords
        case .detail:
            .detail
        case .referenceLinks:
            .links
        }
    }
}
