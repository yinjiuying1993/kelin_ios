import Foundation

@MainActor
@Observable
final class AskAllQuestionsViewModel {
    private(set) var items: [AskHistoryItem] = []
    private(set) var filter: AskHistoryFilter = .all
    private(set) var isLoading = false
    private(set) var loadError: AppError?
    private(set) var hasMore = false

    private var nextCursor: String?
    private var didRetryInvalidCursor = false

    private let askService: any AskServiceProtocol
    private var isOffline: Bool
    private let usesRemoteAPI: Bool

    init(
        askService: any AskServiceProtocol,
        isOffline: Bool,
        usesRemoteAPI: Bool
    ) {
        self.askService = askService
        self.isOffline = isOffline
        self.usesRemoteAPI = usesRemoteAPI
    }

    var loadedCount: Int { items.count }

    var loadErrorMessage: String? {
        loadError.map { ErrorCopy.app($0).message }
    }

    func applyEnvironment(isOffline: Bool) {
        self.isOffline = isOffline
    }

    func loadInitial() async {
        didRetryInvalidCursor = false
        await load(reset: true)
    }

    func loadMore() async {
        guard hasMore, nextCursor != nil, !isLoading else { return }
        await load(reset: false)
    }

    func setFilter(_ newFilter: AskHistoryFilter) async {
        guard filter != newFilter else { return }
        filter = newFilter
        nextCursor = nil
        didRetryInvalidCursor = false
        await load(reset: true)
    }

    private func load(reset: Bool) async {
        if isOffline {
            loadError = .networkUnavailable
            return
        }

        if !usesRemoteAPI {
            let board = AskHistoryBoard.sample
            items = board.filtered(filter)
            hasMore = false
            nextCursor = nil
            loadError = nil
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let page = try await askService.listQuestions(
                view: AskPresentationRules.apiView(for: filter),
                cursor: reset ? nil : nextCursor
            )
            let mapped = page.items.map(AskPresentationRules.mapHistoryItem)
            if reset {
                items = mapped
            } else {
                items.append(contentsOf: mapped)
            }
            nextCursor = page.nextCursor
            hasMore = page.hasMore && page.nextCursor?.isEmpty == false
            loadError = nil
        } catch AppError.invalidCursor {
            nextCursor = nil
            hasMore = false
            if !didRetryInvalidCursor {
                didRetryInvalidCursor = true
                await load(reset: true)
            } else {
                loadError = .invalidCursor
            }
        } catch let error as AppError {
            loadError = error
            if reset {
                items = []
            }
        } catch {
            loadError = .unknown(requestID: "")
            if reset {
                items = []
            }
        }
    }
}
