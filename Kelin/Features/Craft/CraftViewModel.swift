import Foundation

@MainActor
@Observable
final class CraftViewModel {
    private(set) var board: CraftBoard
    private(set) var isLoading = false
    private(set) var loadError: AppError?
    private(set) var hasMore = false
    private(set) var listState: V3GatedListState = .content

    private var nextCursor: String?
    private var didRetryInvalidCursor = false

    private let craftService: any CraftServiceProtocol
    private var isOffline: Bool
    private let hasSpirit: () -> Bool

    init(
        craftService: any CraftServiceProtocol,
        isOffline: Bool,
        hasSpirit: @escaping () -> Bool
    ) {
        self.craftService = craftService
        self.isOffline = isOffline
        self.hasSpirit = hasSpirit
        self.board = CraftBoard(
            treasury: CraftPresentationRules.treasury(totalPoints: 0),
            skills: []
        )
    }

    var isEmpty: Bool {
        board.skills.isEmpty && loadError == nil && !isLoading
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

    func refresh() async {
        didRetryInvalidCursor = false
        await load(reset: true)
    }

    func cacheDetail(_ content: CraftSkillDetailContent) {
        detailCache[content.skill.id] = content
    }

    func cachedDetail(id: String) -> CraftSkillDetailContent? {
        detailCache[id]
    }

    func removeCachedDetail(id: String) {
        detailCache.removeValue(forKey: id)
    }

    private var detailCache: [String: CraftSkillDetailContent] = [:]

    private func load(reset: Bool) async {
        guard hasSpirit() else {
            listState = .spiritRequired
            board = CraftBoard(
                treasury: CraftPresentationRules.treasury(totalPoints: 0),
                skills: []
            )
            loadError = nil
            hasMore = false
            nextCursor = nil
            return
        }

        if isOffline {
            loadError = .networkUnavailable
            listState = .failed(.networkUnavailable)
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let page = try await craftService.listSkills(cursor: reset ? nil : nextCursor)
            if reset {
                board = page.board
            } else {
                board = CraftBoard(
                    treasury: page.board.treasury,
                    skills: board.skills + page.skills
                )
            }
            nextCursor = page.nextCursor
            hasMore = page.hasMore && page.nextCursor?.isEmpty == false
            loadError = nil
            listState = V3SpiritGateRules.listLoadState(
                hasSpirit: true,
                itemCount: board.skills.count,
                fetchError: nil
            )
        } catch AppError.invalidCursor {
            nextCursor = nil
            hasMore = false
            if !didRetryInvalidCursor {
                didRetryInvalidCursor = true
                await load(reset: true)
            } else {
                loadError = .invalidCursor
                listState = .failed(.invalidCursor)
            }
        } catch let error as AppError {
            loadError = error
            listState = V3SpiritGateRules.listLoadState(
                hasSpirit: true,
                itemCount: nil,
                fetchError: error
            )
            if reset {
                board = CraftBoard(
                    treasury: CraftPresentationRules.treasury(totalPoints: 0),
                    skills: []
                )
            }
        } catch {
            loadError = .unknown(requestID: "")
            listState = .failed(.unknown(requestID: ""))
        }
    }
}
