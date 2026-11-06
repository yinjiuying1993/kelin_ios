import Foundation

@MainActor
@Observable
final class AskMatchingViewModel {
    let questionText: String
    private(set) var context: AskMatchingContext
    private(set) var isRunning = false
    private(set) var loadError: AppError?
    private(set) var outcome: Outcome?

    enum Outcome: Equatable, Sendable {
        case matched(AskAnswerContent)
        case unmatched(question: String)
    }

    private let askService: any AskServiceProtocol
    private let clientIDs: V3ClientIDStore
    private let accountUserID: () -> UUID?
    private let usesRemoteAPI: Bool
    private var isOffline: Bool

    init(
        questionText: String,
        askService: any AskServiceProtocol,
        clientIDs: V3ClientIDStore,
        accountUserID: @escaping () -> UUID?,
        usesRemoteAPI: Bool,
        isOffline: Bool
    ) {
        self.questionText = questionText
        self.context = AskMatchingContext.pending(question: questionText)
        self.askService = askService
        self.clientIDs = clientIDs
        self.accountUserID = accountUserID
        self.usesRemoteAPI = usesRemoteAPI
        self.isOffline = isOffline
    }

    var loadErrorMessage: String? {
        loadError.map { ErrorCopy.app($0).message }
    }

    func applyEnvironment(isOffline: Bool) {
        self.isOffline = isOffline
    }

    func runMatch() async {
        guard outcome == nil, !isRunning else { return }
        loadError = nil

        if isOffline {
            loadError = .networkUnavailable
            return
        }

        isRunning = true
        defer { isRunning = false }

        do {
            let result: AskSubmitQuestionResult
            if usesRemoteAPI {
                guard let accountUserID = accountUserID() else {
                    throw AppError.unauthenticated
                }
                let clientID = try await clientIDs.clientID(
                    for: V3ClientIDStore.askMatchKey,
                    accountUserID: accountUserID
                )
                result = try await askService.submitQuestion(clientID: clientID, text: questionText)
                try? await clientIDs.forget(key: V3ClientIDStore.askMatchKey, accountUserID: accountUserID)
            } else {
                try await Task.sleep(for: .milliseconds(900))
                result = try await askService.submitQuestion(clientID: UUID(), text: questionText)
            }

            if result.matched, let question = result.question {
                let content = AskMapper.mapAnswerContent(question)
                context = AskMatchingContext(question: questionText, skillTitle: content.skillTitle)
                outcome = .matched(content)
            } else {
                outcome = .unmatched(question: questionText)
            }
        } catch let error as AppError {
            loadError = error
        } catch {
            loadError = .unknown(requestID: "")
        }
    }
}
