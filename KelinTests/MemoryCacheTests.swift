import XCTest
@testable import Kelin

final class MemoryCacheTests: XCTestCase {
    func testMergeDedupesByIDAndDropsTombstones() {
        let first = MemoryDraftFixtures.preference
        let updated = MemorySummary(
            id: first.id,
            type: first.type,
            summary: "请叫我阿年",
            status: first.status,
            createdAt: first.createdAt,
            version: 2
        )
        let merged = MemoryCacheRules.merge(
            existing: [first, MemoryDraftFixtures.knowledge],
            incoming: [updated],
            tombstones: [MemoryTombstone(id: MemoryDraftFixtures.knowledge.id, deletedAt: first.createdAt)]
        )

        XCTAssertEqual(merged.map(\.id), [first.id])
        XCTAssertEqual(merged.first?.summary, "请叫我阿年")
        XCTAssertEqual(merged.first?.version, 2)
    }

    func testLaterPageKeepsStableIDAndCannotRestoreTombstone() {
        let current = MemorySummary(
            id: MemoryDraftFixtures.preference.id,
            type: MemoryDraftFixtures.preference.type,
            summary: "请叫我阿年",
            status: "active",
            createdAt: MemoryDraftFixtures.preference.createdAt,
            version: 2
        )
        let stale = MemorySummary(
            id: current.id,
            type: current.type,
            summary: "不要叫宝宝，要叫阿年",
            status: "active",
            createdAt: current.createdAt,
            version: 1
        )
        let hidden = Set([MemoryDraftFixtures.knowledge.id])
        let merged = MemoryCacheRules.merge(
            existing: [current],
            incoming: [stale, MemoryDraftFixtures.knowledge],
            tombstones: [],
            previouslyHidden: hidden
        )

        XCTAssertEqual(merged.map(\.id), [current.id])
        XCTAssertEqual(merged.first?.summary, "请叫我阿年")
        XCTAssertEqual(merged.first?.version, 2)
    }

    func testClearMutationEmptiesCacheWithoutTombstones() {
        let mutation = MemoryMutation(
            resourceType: "memory_clear",
            resourceID: UUID(),
            resourceStatus: nil,
            patch: SessionPatch(
                snapshotVersion: 9,
                spirit: nil,
                preferences: nil,
                room: nil,
                onboarding: nil,
                clearsAllMemories: true,
                serverTime: nil
            )
        )

        let remaining = MemoryCacheRules.applyMutation(
            existing: MemoryDraftFixtures.s07Samples,
            mutation: mutation
        )
        XCTAssertTrue(remaining.isEmpty)
    }

    func testOldBootstrapCannotResurrectHiddenIDs() {
        let hidden = Set([MemoryDraftFixtures.preference.id])
        let kept = MemoryCacheRules.rejectResurrection(
            MemoryDraftFixtures.s07Samples,
            hiddenIDs: hidden
        )
        XCTAssertFalse(kept.contains(where: { $0.id == MemoryDraftFixtures.preference.id }))
        XCTAssertEqual(kept.count, 2)
    }

    func testSourceBadgeHidesMemoryRefsOnly() {
        let memoryID = MemoryDraftFixtures.preference.id
        let refs = [
            MessageSourceRef(kind: "memory", title: "记忆", memoryID: memoryID),
            MessageSourceRef(kind: "web", title: "来源", memoryID: nil, url: "https://example.com"),
        ]
        let visible = MemoryCitationRules.visible(refs, hiddenMemoryIDs: [memoryID])
        XCTAssertEqual(visible.map(\.kind), ["web"])
    }
}

@MainActor
final class MemoryPagingTests: XCTestCase {
    func testLoadMoreUsesServerCursorAndKeepsTombstone() async {
        let current = MemorySummary(
            id: MemoryDraftFixtures.preference.id,
            type: "preference",
            summary: "请叫我阿年",
            status: "active",
            createdAt: MemoryDraftFixtures.preference.createdAt,
            version: 2
        )
        let stale = MemorySummary(
            id: current.id,
            type: current.type,
            summary: "不要叫宝宝，要叫阿年",
            status: "active",
            createdAt: current.createdAt,
            version: 1
        )
        let removed = MemoryDraftFixtures.knowledge
        let service = PagingMemoryService(pages: [
            MemoryPage(
                items: [current],
                tombstones: [MemoryTombstone(id: removed.id, deletedAt: current.createdAt)],
                nextCursor: "kelin.mem.v1.page-2",
                hasMore: true,
                snapshotAt: current.createdAt
            ),
            MemoryPage(
                items: [stale, removed],
                tombstones: [],
                nextCursor: nil,
                hasMore: false,
                snapshotAt: current.createdAt
            ),
            MemoryPage(
                items: [removed],
                tombstones: [],
                nextCursor: nil,
                hasMore: false,
                snapshotAt: current.createdAt
            ),
        ])
        let model = MemoryViewModel(
            memories: [current, removed],
            spiritName: "雾生",
            isOffline: false,
            memoryService: service
        )

        await model.loadInitial()
        await model.loadMore()

        let requests = await service.requests
        XCTAssertEqual(requests.map(\.cursor), [nil, "kelin.mem.v1.page-2"])
        XCTAssertEqual(requests.map(\.filter), [.all, .all])
        XCTAssertEqual(model.memories.map(\.id), [current.id])
        XCTAssertEqual(model.memories.first?.summary, "请叫我阿年")

        model.applySnapshotUpdate(
            memories: [current, removed],
            spiritName: "雾生",
            isOffline: false
        )
        XCTAssertEqual(model.memories.map(\.id), [current.id])

        await model.setFilter(.knowledge)
        let afterFilter = await service.requests
        XCTAssertEqual(afterFilter.last?.filter, .knowledge)
        XCTAssertNil(afterFilter.last?.cursor)
        XCTAssertTrue(model.memories.isEmpty)
    }
}

private actor PagingMemoryService: MemoryServiceProtocol {
    struct Request: Equatable {
        let filter: MemoryFilter
        let cursor: String?
    }

    var pages: [MemoryPage]
    private(set) var requests: [Request] = []

    init(pages: [MemoryPage]) {
        self.pages = pages
    }

    func list(filter: MemoryFilter, cursor: String?, limit: Int) async throws -> MemoryPage {
        requests.append(Request(filter: filter, cursor: cursor))
        guard !pages.isEmpty else {
            throw AppError.notFound
        }
        return pages.removeFirst()
    }

    func correct(id: UUID, expectedVersion: Int, summary: String, clientID: UUID) async throws -> MemoryMutation {
        throw AppError.notFound
    }

    func seal(id: UUID, expectedVersion: Int, clientID: UUID) async throws -> MemoryMutation {
        throw AppError.notFound
    }

    func delete(id: UUID, expectedVersion: Int, clientID: UUID) async throws -> MemoryMutation {
        throw AppError.notFound
    }

    func clearAll(clientID: UUID) async throws -> MemoryMutation {
        throw AppError.notFound
    }
}
