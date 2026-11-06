import Foundation

@MainActor
@Observable
final class AskAnswerViewModel {
    private(set) var header: AskAnswerContent
    private(set) var turns: [AskTurn] = []
    private(set) var isReviewPending = true
    private(set) var isSending = false
    private(set) var followUpError: AppError?

    private let askService: any AskServiceProtocol
    private let clientIDs: V3ClientIDStore
    private let accountUserID: () -> UUID?
    private let usesRemoteAPI: Bool
    private var isOffline: Bool

    init(
        initialContent: AskAnswerContent,
        askService: any AskServiceProtocol,
        clientIDs: V3ClientIDStore,
        accountUserID: @escaping () -> UUID?,
        usesRemoteAPI: Bool,
        isOffline: Bool
    ) {
        self.header = initialContent
        self.turns = initialContent.turns
        self.isReviewPending = initialContent.isReviewPending
        self.askService = askService
        self.clientIDs = clientIDs
        self.accountUserID = accountUserID
        self.usesRemoteAPI = usesRemoteAPI
        self.isOffline = isOffline
    }

    var canSendFollowUp: Bool {
        isReviewPending && !isSending && !isOffline
    }

    var followUpErrorMessage: String? {
        followUpError.map { ErrorCopy.app($0).message }
    }

    func applyEnvironment(isOffline: Bool) {
        self.isOffline = isOffline
    }

    func bootstrapIfNeeded() async {
        guard usesRemoteAPI else {
            if turns.isEmpty {
                turns = AskMapper.displayTurns(for: header)
            }
            return
        }
        await reloadDetail()
    }

    func sendFollowUp(_ rawText: String) async {
        guard canSendFollowUp else { return }
        followUpError = nil

        var sentText: String?
        do {
            let text = try AskQuestionRules.normalizedTurnText(rawText)
            sentText = text
            turns.append(AskTurn(role: "user", text: text))
            isSending = true
            defer { isSending = false }

            guard let accountUserID = accountUserID() else {
                throw AppError.unauthenticated
            }

            let clientID = try await clientIDs.clientID(
                for: V3ClientIDStore.askTurnKey(header.questionID),
                accountUserID: accountUserID
            )
            let reply = try await askService.sendFollowUpTurn(
                questionID: header.questionID,
                clientID: clientID,
                text: text
            )
            turns.append(AskTurn(role: "spirit", text: reply))
            try? await clientIDs.forget(
                key: V3ClientIDStore.askTurnKey(header.questionID),
                accountUserID: accountUserID
            )
            await reloadDetail(keepingSentText: text)
        } catch AppError.askClosed {
            removeOptimisticUserTurn(sentText)
            isReviewPending = false
            followUpError = .askClosed
        } catch let error as AppError {
            removeOptimisticUserTurn(sentText)
            followUpError = error
        } catch {
            removeOptimisticUserTurn(sentText)
            followUpError = .unknown(requestID: "")
        }
    }

    private func removeOptimisticUserTurn(_ text: String?) {
        guard let text, let last = turns.last, last.role == "user", last.text == text else { return }
        turns.removeLast()
    }

    private func reloadDetail(keepingSentText: String? = nil) async {
        do {
            let record = try await askService.fetchQuestion(questionID: header.questionID)
            let refreshed = AskMapper.mapAnswerContent(record)
            header = refreshed
            let serverHasSentText = keepingSentText.map { sent in
                refreshed.turns.contains { $0.role == "user" && $0.text == sent }
            } ?? true
            if serverHasSentText {
                turns = refreshed.turns
            }
            isReviewPending = refreshed.isReviewPending
        } catch {
            if turns.isEmpty {
                turns = AskMapper.displayTurns(for: header)
            }
        }
    }
}
