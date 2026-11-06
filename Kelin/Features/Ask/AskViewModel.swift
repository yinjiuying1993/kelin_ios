import Foundation

@MainActor
@Observable
final class AskViewModel {
    private(set) var board = AskBoard(recent: [], helpCount: 0)
    private(set) var isLoading = false
    private(set) var loadError: AppError?

    private let askService: any AskServiceProtocol
    private var isOffline: Bool
    private let hasSpirit: () -> Bool
    private let usesRemoteAPI: Bool

    init(
        askService: any AskServiceProtocol,
        isOffline: Bool,
        hasSpirit: @escaping () -> Bool,
        usesRemoteAPI: Bool
    ) {
        self.askService = askService
        self.isOffline = isOffline
        self.hasSpirit = hasSpirit
        self.usesRemoteAPI = usesRemoteAPI
    }

    var loadErrorMessage: String? {
        loadError.map { ErrorCopy.app($0).message }
    }

    func applyEnvironment(isOffline: Bool) {
        self.isOffline = isOffline
    }

    func loadInitial() async {
        await refresh()
    }

    func refresh() async {
        guard hasSpirit() else {
            board = AskBoard(recent: [], helpCount: 0)
            loadError = nil
            return
        }

        if isOffline {
            loadError = .networkUnavailable
            return
        }

        if !usesRemoteAPI {
            board = AskBoard.sample
            loadError = nil
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let records = try await askService.fetchRecentQuestions()
            board = AskBoard(
                recent: records.map(AskPresentationRules.mapRecentRecord),
                helpCount: 0
            )
            loadError = nil
        } catch let error as AppError {
            loadError = error
            board = AskBoard(recent: [], helpCount: 0)
        } catch {
            loadError = .unknown(requestID: "")
            board = AskBoard(recent: [], helpCount: 0)
        }
    }
}
