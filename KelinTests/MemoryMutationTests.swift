import XCTest
@testable import Kelin

final class MemoryMutationTests: XCTestCase {
    func testSummaryBounds() {
        XCTAssertThrowsError(try MemoryMutationRules.validateSummary(""))
        XCTAssertThrowsError(try MemoryMutationRules.validateSummary(String(repeating: "啊", count: 501)))
        XCTAssertEqual(try MemoryMutationRules.validateSummary("阿"), "阿")
        XCTAssertEqual(
            try MemoryMutationRules.validateSummary(String(repeating: "阿", count: 500)).count,
            500
        )
    }

    func testClearAllRequiresOnline() {
        XCTAssertFalse(MemoryMutationRules.canClearAll(isOffline: true))
        XCTAssertTrue(MemoryMutationRules.canClearAll(isOffline: false))
        XCTAssertEqual(MemoryMutationRules.clearConfirm, "CLEAR_ALL_MEMORIES")
    }

    func testMockCorrectIsIdempotentForSameClientID() async throws {
        let service = MockMemoryService(items: [MemoryDraftFixtures.preference])
        let clientID = UUID(uuidString: "70000000-0000-4000-8000-000000000001")!
        let first = try await service.correct(
            id: MemoryDraftFixtures.preference.id,
            expectedVersion: 1,
            summary: "请叫我阿年",
            clientID: clientID
        )
        let second = try await service.correct(
            id: MemoryDraftFixtures.preference.id,
            expectedVersion: 1,
            summary: "请叫我阿年",
            clientID: clientID
        )
        XCTAssertEqual(first.patch.memoriesUpsert.first?.version, 2)
        XCTAssertEqual(second.patch.memoriesUpsert.first?.summary, "请叫我阿年")

        do {
            _ = try await service.correct(
                id: MemoryDraftFixtures.preference.id,
                expectedVersion: 2,
                summary: "换一个摘要",
                clientID: clientID
            )
            XCTFail("expected idempotency conflict")
        } catch AppError.conflict {
            // expected
        }
    }

    func testFilterChangeMustDropCursor() throws {
        let first = try APIEndpoint.memories(filter: .all, cursor: "kelin.mem.v1.old", limit: 30)
        let changed = try APIEndpoint.memories(filter: .relationship, cursor: nil, limit: 30)
        for filter in [MemoryFilter.preference, .knowledge, .relationship] {
            let endpoint = try APIEndpoint.memories(filter: filter, cursor: nil, limit: 30)
            XCTAssertTrue(endpoint.path.contains("filter=\(filter.rawValue)"))
        }
        XCTAssertTrue(first.path.contains("cursor="))
        XCTAssertFalse(changed.path.contains("cursor="))
        XCTAssertTrue(changed.path.contains("filter=relationship"))
    }
}

@MainActor
final class MemoryCorrectionTests: XCTestCase {
    func testPatchSummaryReplacesTheRowWithoutChangingTraits() async {
        let original = MemoryDraftFixtures.preference
        let spirit = correctionSpirit()
        let store = SessionStore()
        store.replace(with: correctionSnapshot(spirit: spirit, memories: [original], version: 10))

        let corrected = MemorySummary(
            id: original.id,
            type: original.type,
            summary: "请叫我阿年",
            status: "active",
            createdAt: original.createdAt,
            version: 2,
            tags: original.tags,
            salience: original.salience,
            confidence: original.confidence
        )
        let service = CorrectionMemoryService(mutation: memoryMutation(original.id, memories: [corrected], version: 11))
        let model = MemoryViewModel(
            memories: [original],
            spiritName: spirit.name,
            isOffline: false,
            memoryService: service,
            onPatch: { patch in
                try? store.apply(patch)
            }
        )
        model.select(original.id)
        model.correctionDraft = "  请叫我阿年  "
        await model.submitCorrect()

        XCTAssertEqual(model.memories.first?.summary, "请叫我阿年")
        XCTAssertEqual(model.memories.first?.salience, original.salience)
        XCTAssertEqual(model.memories.first?.confidence, original.confidence)
        XCTAssertEqual(model.memories.first?.type, original.type)
        XCTAssertEqual(store.snapshot?.latestMemories.first?.summary, "请叫我阿年")
        let sent = await service.summaries
        XCTAssertEqual(sent, ["请叫我阿年"])
    }

    func testMissingPatchKeepsOldSummaryUntilNewerBootstrap() async {
        let original = MemoryDraftFixtures.preference
        let service = CorrectionMemoryService(
            mutation: memoryMutation(original.id, memories: [], version: 11)
        )
        let model = MemoryViewModel(
            memories: [original],
            spiritName: "雾生",
            isOffline: false,
            memoryService: service
        )
        model.select(original.id)
        model.correctionDraft = "请叫我阿年"
        await model.submitCorrect()
        XCTAssertEqual(model.memories.first?.summary, original.summary)
        XCTAssertEqual(model.memories.first?.version, original.version)

        let newer = MemorySummary(
            id: original.id,
            type: original.type,
            summary: "请叫我阿年",
            status: "active",
            createdAt: original.createdAt,
            version: 2,
            tags: original.tags,
            salience: original.salience,
            confidence: original.confidence
        )
        model.applySnapshotUpdate(memories: [newer], spiritName: "雾生", isOffline: false)
        XCTAssertEqual(model.memories.first?.summary, "请叫我阿年")
        XCTAssertEqual(model.memories.first?.salience, original.salience)

        model.applySnapshotUpdate(memories: [original], spiritName: "雾生", isOffline: false)
        XCTAssertEqual(model.memories.first?.summary, "请叫我阿年")
        XCTAssertEqual(model.memories.first?.version, 2)
    }

    func testOutOfRangeCorrectionDoesNotSend() async {
        let original = MemoryDraftFixtures.preference
        let service = CorrectionMemoryService(
            mutation: memoryMutation(original.id, memories: [], version: 11)
        )
        let model = MemoryViewModel(
            memories: [original],
            spiritName: "雾生",
            isOffline: false,
            memoryService: service
        )
        model.select(original.id)
        model.correctionDraft = String(repeating: "啊", count: 501)
        await model.submitCorrect()

        let sent = await service.summaries
        XCTAssertTrue(sent.isEmpty)
        XCTAssertEqual(model.memories.first?.summary, original.summary)
        XCTAssertEqual(model.mutationError, .invalidInput(craftFieldKey: nil))
    }

    func testCorrectBodyCarriesSummaryOnly() throws {
        let data = try APIDecoding.encodeBody(
            MemoryPatchRequestDTO(
                clientID: UUID(uuidString: "70000000-0000-4000-8000-000000000001")!,
                expectedVersion: 1,
                action: "correct",
                summary: "请叫我阿年"
            )
        )
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(object["action"] as? String, "correct")
        XCTAssertEqual(object["summary"] as? String, "请叫我阿年")
        XCTAssertNil(object["salience"])
        XCTAssertNil(object["confidence"])
        XCTAssertNil(object["traits"])
        XCTAssertNil(object["personality_delta"])
    }
}

private func memoryMutation(_ id: UUID, memories: [MemorySummary], version: Int) -> MemoryMutation {
    MemoryMutation(
        resourceType: "memory",
        resourceID: id,
        resourceStatus: "active",
        patch: SessionPatch(
            snapshotVersion: version,
            spirit: nil,
            preferences: nil,
            room: nil,
            onboarding: nil,
            memoriesUpsert: memories,
            serverTime: MemoryDraftFixtures.preference.createdAt
        )
    )
}

private func correctionSpirit() -> Spirit {
    Spirit(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000101")!,
        userID: UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!,
        name: "雾生",
        egg: .warm,
        inviteCode: "ABCD2345",
        stage: .whelp,
        status: .home,
        preferences: SpiritPreferences(
            ttsOn: false,
            pushOn: false,
            visitOn: true,
            dndStart: "23:00",
            dndEnd: "08:00",
            timezone: "Asia/Shanghai",
            defaultCity: nil,
            locationWeatherOn: false,
            remoteSearchOn: true
        ),
        awayUntil: nil,
        studyUntil: nil,
        lastInteractAt: Date(timeIntervalSince1970: 1_700_000_000),
        createdAt: Date(timeIntervalSince1970: 1_700_000_000),
        updatedAt: Date(timeIntervalSince1970: 1_700_000_000),
        version: 1
    )
}

private func correctionSnapshot(spirit: Spirit, memories: [MemorySummary], version: Int) -> BootstrapSnapshot {
    BootstrapSnapshot(
        schemaVersion: 2,
        snapshotVersion: version,
        apiVersion: "v1",
        spirit: spirit,
        room: nil,
        onboarding: OnboardingState(required: false, step: 5, totalSteps: 5, completedAt: nil),
        latestMemories: memories,
        unreadPostcards: [],
        quotas: [],
        featureFlags: FeatureFlags(remoteSearch: false),
        serverTime: Date(timeIntervalSince1970: 1_778_000_000)
    )
}

private actor CorrectionMemoryService: MemoryServiceProtocol {
    let mutation: MemoryMutation
    private(set) var summaries: [String] = []

    init(mutation: MemoryMutation) {
        self.mutation = mutation
    }

    func list(filter: MemoryFilter, cursor: String?, limit: Int) async throws -> MemoryPage {
        throw AppError.notFound
    }

    func correct(id: UUID, expectedVersion: Int, summary: String, clientID: UUID) async throws -> MemoryMutation {
        summaries.append(summary)
        return mutation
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

@MainActor
final class MemoryRemovalTests: XCTestCase {
    func testPermanentFailureRestoresTheMemoryAndItsReference() async throws {
        let original = MemoryDraftFixtures.preference
        let spirit = correctionSpirit()
        let session = SessionStore()
        session.replace(with: correctionSnapshot(spirit: spirit, memories: [original], version: 10))
        let localStore = LocalStore(modelContainer: try KelinModelContainerFactory.makeInMemoryContainer())
        let service = RemovalMemoryService(sealError: .conflict)
        var sawTombstone = false
        let model = MemoryViewModel(
            memories: [original],
            spiritName: spirit.name,
            isOffline: false,
            memoryService: service,
            localStore: localStore,
            clientIDs: MemoryClientIDStore(localStore: localStore),
            accountUserID: spirit.userID,
            snapshotVersionSource: session,
            onPatch: { patch in
                if patch.memoryTombstones.contains(where: { $0.id == original.id }) {
                    sawTombstone = true
                }
                try? session.apply(patch)
            }
        )

        model.select(original.id)
        await model.submitSeal()

        XCTAssertEqual(await service.sealCount, 1)
        XCTAssertEqual(model.memories.map(\.id), [original.id])
        XCTAssertEqual(model.memories.first?.summary, original.summary)
        XCTAssertEqual(session.snapshot?.latestMemories.map(\.id), [original.id])
        XCTAssertTrue(sawTombstone)
        XCTAssertEqual(model.mutationError, .conflict)
    }

    func testOfflineSealHidesAndQueuesTheRequest() async throws {
        let original = MemoryDraftFixtures.preference
        let localStore = LocalStore(modelContainer: try KelinModelContainerFactory.makeInMemoryContainer())
        let accountID = UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!
        let service = RemovalMemoryService()
        let session = SessionStore()
        session.replace(with: correctionSnapshot(spirit: correctionSpirit(), memories: [original], version: 4))
        let model = MemoryViewModel(
            memories: [original],
            spiritName: "雾生",
            isOffline: true,
            memoryService: service,
            localStore: localStore,
            clientIDs: MemoryClientIDStore(localStore: localStore),
            accountUserID: accountID,
            snapshotVersionSource: session,
            onPatch: { try? session.apply($0) }
        )

        model.select(original.id)
        await model.submitSeal()

        XCTAssertEqual(await service.sealCount, 0)
        XCTAssertTrue(model.memories.isEmpty)
        XCTAssertTrue(session.snapshot?.latestMemories.isEmpty == true)
        let pending = try await localStore.fetchPendingOperations(accountUserID: accountID)
        XCTAssertEqual(pending.map(\.kind), [.memorySeal])
        XCTAssertEqual(pending.first?.state, .pending)

        model.applySnapshotUpdate(spiritName: "雾生", isOffline: false)
        await model.flushQueuedRemovals()

        XCTAssertEqual(await service.sealCount, 1)
        XCTAssertTrue(model.memories.isEmpty)
        let remaining = try await localStore.fetchPendingOperations(accountUserID: accountID)
        XCTAssertTrue(remaining.isEmpty)
    }

    func testDeleteSendsAndDropsTheRow() async {
        let original = MemoryDraftFixtures.preference
        let service = RemovalMemoryService()
        let model = MemoryViewModel(
            memories: [original],
            spiritName: "雾生",
            isOffline: false,
            memoryService: service
        )

        model.select(original.id)
        await model.submitDelete()

        XCTAssertEqual(await service.deleteCount, 1)
        XCTAssertTrue(model.memories.isEmpty)
        XCTAssertNil(model.mutationError)
    }
}

private actor RemovalMemoryService: MemoryServiceProtocol {
    var sealError: AppError?
    private(set) var sealCount = 0
    private(set) var deleteCount = 0

    init(sealError: AppError? = nil) {
        self.sealError = sealError
    }

    func list(filter: MemoryFilter, cursor: String?, limit: Int) async throws -> MemoryPage {
        throw AppError.notFound
    }

    func correct(id: UUID, expectedVersion: Int, summary: String, clientID: UUID) async throws -> MemoryMutation {
        throw AppError.notFound
    }

    func seal(id: UUID, expectedVersion: Int, clientID: UUID) async throws -> MemoryMutation {
        sealCount += 1
        if let sealError {
            throw sealError
        }
        return memoryMutation(id, memories: [], version: 11)
    }

    func delete(id: UUID, expectedVersion: Int, clientID: UUID) async throws -> MemoryMutation {
        deleteCount += 1
        return MemoryMutation(
            resourceType: "memory",
            resourceID: id,
            resourceStatus: "deleted",
            patch: SessionPatch(
                snapshotVersion: 11,
                spirit: nil,
                preferences: nil,
                room: nil,
                onboarding: nil,
                memoryTombstones: [MemoryTombstone(id: id, deletedAt: Date(timeIntervalSince1970: 1_778_000_100))],
                serverTime: nil
            )
        )
    }

    func clearAll(clientID: UUID) async throws -> MemoryMutation {
        throw AppError.notFound
    }
}

@MainActor
final class MemorySessionPatchTests: XCTestCase {
    func testSessionStoreAppliesTombstoneAndClear() throws {
        let store = SessionStore()
        let snapshot = BootstrapSnapshot(
            schemaVersion: 2,
            snapshotVersion: 10,
            apiVersion: "v1",
            spirit: nil,
            room: nil,
            onboarding: OnboardingState(required: false, step: 5, totalSteps: 5, completedAt: Date()),
            latestMemories: MemoryDraftFixtures.s07Samples,
            unreadPostcards: [],
            quotas: [],
            featureFlags: FeatureFlags(remoteSearch: false),
            serverTime: Date()
        )
        store.replace(with: snapshot)

        try store.apply(
            SessionPatch(
                snapshotVersion: 11,
                spirit: nil,
                preferences: nil,
                room: nil,
                onboarding: nil,
                memoryTombstones: [
                    MemoryTombstone(id: MemoryDraftFixtures.preference.id, deletedAt: Date()),
                ],
                serverTime: Date()
            )
        )
        XCTAssertFalse(store.snapshot?.latestMemories.contains(where: { $0.id == MemoryDraftFixtures.preference.id }) ?? true)

        try store.apply(
            SessionPatch(
                snapshotVersion: 12,
                spirit: nil,
                preferences: nil,
                room: nil,
                onboarding: nil,
                clearsAllMemories: true,
                serverTime: Date()
            )
        )
        XCTAssertEqual(store.snapshot?.latestMemories, [])
    }
}
