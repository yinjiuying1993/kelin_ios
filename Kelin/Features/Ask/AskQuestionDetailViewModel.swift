import Foundation

@MainActor
@Observable
final class AskQuestionDetailViewModel {
    private(set) var content: AskQuestionDetailContent?
    private(set) var isLoading = false
    private(set) var loadError: AppError?

    private let questionID: String
    private let askService: any AskServiceProtocol
    private let usesRemoteAPI: Bool
    private var isOffline: Bool

    init(
        questionID: String,
        askService: any AskServiceProtocol,
        usesRemoteAPI: Bool,
        isOffline: Bool
    ) {
        self.questionID = questionID
        self.askService = askService
        self.usesRemoteAPI = usesRemoteAPI
        self.isOffline = isOffline
    }

    var loadErrorMessage: String? {
        loadError.map { ErrorCopy.app($0).message }
    }

    func applyEnvironment(isOffline: Bool) {
        self.isOffline = isOffline
    }

    func load() async {
        if isOffline {
            loadError = .networkUnavailable
            return
        }

        if !usesRemoteAPI {
            content = AskQuestionDetailContent.forRecord(id: questionID)
            loadError = content == nil ? .notFound : nil
            return
        }

        guard let uuid = UUID(uuidString: questionID) else {
            loadError = .notFound
            content = nil
            return
        }

        isLoading = true
        loadError = nil
        defer { isLoading = false }

        do {
            let record = try await askService.fetchQuestion(questionID: uuid)
            content = AskMapper.mapDetailContent(record)
        } catch let error as AppError {
            loadError = error
            content = nil
        } catch {
            loadError = .unknown(requestID: "")
            content = nil
        }
    }
}
