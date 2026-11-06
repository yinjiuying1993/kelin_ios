import XCTest
@testable import Kelin

@MainActor
final class SessionStoreTests: XCTestCase {
    private var store: SessionStore!

    override func setUp() {
        super.setUp()
        store = SessionStore()
    }

    func testReplaceSetsSnapshotAndClearsRefreshFlag() throws {
        let snapshot = try makeOnboardingSnapshot(version: 12)

        store.replace(with: snapshot)

        XCTAssertEqual(store.snapshot, snapshot)
        XCTAssertFalse(store.needsBootstrapRefresh)
    }

    func testApplyHigherVersionPatchMergesFields() throws {
        let base = try makeOnboardingSnapshot(version: 12)
        store.replace(with: base)

        let updatedSpirit = try XCTUnwrap(base.spirit)
        var patchedSpirit = updatedSpirit
        patchedSpirit.name = "雾生"
        patchedSpirit.version = 13

        let patch = SessionPatch(
            snapshotVersion: 13,
            spirit: patchedSpirit,
            preferences: nil,
            room: RoomSnapshot(
                stageImageKey: "awake_image",
                letterKey: nil,
                textStatus: "外出",
                status: .away
            ),
            onboarding: OnboardingState(
                required: true,
                step: 4,
                totalSteps: 5,
                completedAt: nil
            ),
            serverTime: base.serverTime.addingTimeInterval(60)
        )

        try store.apply(patch)

        XCTAssertEqual(store.snapshot?.snapshotVersion, 13)
        XCTAssertEqual(store.snapshot?.spirit?.name, "雾生")
        XCTAssertEqual(store.snapshot?.room?.status, .away)
        XCTAssertEqual(store.snapshot?.room?.stageImageKey, "awake_image")
        XCTAssertEqual(store.snapshot?.onboarding.step, 4)
        XCTAssertFalse(store.needsBootstrapRefresh)
    }

    func testClearAllDropsMemoriesAndAppliesServerStage() throws {
        let base = try makeOnboardingSnapshot(version: 12)
        var spirit = try XCTUnwrap(base.spirit)
        spirit.stage = .formed
        let formedRoom = RoomSnapshot(
            stageImageKey: "formed_image",
            letterKey: base.room?.letterKey,
            textStatus: base.room?.textStatus ?? "",
            status: base.room?.status ?? .home
        )
        store.replace(
            with: BootstrapSnapshot(
                schemaVersion: base.schemaVersion,
                snapshotVersion: 12,
                apiVersion: base.apiVersion,
                spirit: spirit,
                room: formedRoom,
                onboarding: base.onboarding,
                latestMemories: MemoryDraftFixtures.s07Samples,
                unreadPostcards: base.unreadPostcards,
                quotas: base.quotas,
                featureFlags: base.featureFlags,
                serverTime: base.serverTime
            )
        )

        var rolledBack = spirit
        rolledBack.stage = .whelp
        try store.apply(
            SessionPatch(
                snapshotVersion: 13,
                spirit: rolledBack,
                preferences: nil,
                room: RoomSnapshot(
                    stageImageKey: "whelp_image",
                    letterKey: nil,
                    textStatus: "在家",
                    status: .home
                ),
                onboarding: nil,
                clearsAllMemories: true,
                serverTime: base.serverTime
            )
        )

        XCTAssertEqual(store.snapshot?.latestMemories, [])
        XCTAssertEqual(store.snapshot?.spirit?.stage, .whelp)
        XCTAssertEqual(store.snapshot?.room?.stageImageKey, "whelp_image")
        XCTAssertEqual(store.memoryClearCount, 1)
        XCTAssertFalse(MemoryMutationRules.clearAllConfirmMessage().contains("重生"))
    }

    func testCorrectAndSealApplyServerStage() throws {
        let base = try makeOnboardingSnapshot(version: 12)
        var spirit = try XCTUnwrap(base.spirit)
        spirit.stage = .formed
        store.replace(with: formedSnapshot(base, spirit: spirit, memories: [MemoryDraftFixtures.preference], version: 12))

        var younger = spirit
        younger.stage = .whelp
        let corrected = MemorySummary(
            id: MemoryDraftFixtures.preference.id,
            type: MemoryDraftFixtures.preference.type,
            summary: "改成叫阿年",
            status: "active",
            createdAt: MemoryDraftFixtures.preference.createdAt,
            version: 2,
            tags: MemoryDraftFixtures.preference.tags,
            salience: MemoryDraftFixtures.preference.salience,
            confidence: MemoryDraftFixtures.preference.confidence
        )
        try store.apply(
            SessionPatch(
                snapshotVersion: 13,
                spirit: younger,
                preferences: nil,
                room: youngerRoom(),
                onboarding: nil,
                memoriesUpsert: [corrected],
                serverTime: base.serverTime
            )
        )

        XCTAssertEqual(store.snapshot?.spirit?.stage, .whelp)
        XCTAssertEqual(store.snapshot?.room?.stageImageKey, "whelp_image")
        XCTAssertEqual(store.snapshot?.latestMemories.first?.summary, "改成叫阿年")

        try store.apply(
            SessionPatch(
                snapshotVersion: 14,
                spirit: younger,
                preferences: nil,
                room: youngerRoom(),
                onboarding: nil,
                memoryTombstones: [
                    MemoryTombstone(id: corrected.id, deletedAt: corrected.createdAt)
                ],
                serverTime: base.serverTime
            )
        )

        XCTAssertEqual(store.snapshot?.spirit?.stage, .whelp)
        XCTAssertEqual(store.snapshot?.room?.stageImageKey, "whelp_image")
        XCTAssertFalse(store.snapshot?.latestMemories.contains(where: { $0.id == corrected.id }) ?? true)
    }

    func testServerStageAdvanceStillReplacesTheImage() throws {
        let base = try makeOnboardingSnapshot(version: 12)
        var spirit = try XCTUnwrap(base.spirit)
        spirit.stage = .formed
        store.replace(with: formedSnapshot(base, spirit: spirit, memories: [], version: 12))

        var awake = spirit
        awake.stage = .awake
        try store.apply(
            SessionPatch(
                snapshotVersion: 13,
                spirit: awake,
                preferences: nil,
                room: RoomSnapshot(
                    stageImageKey: "awake_image",
                    letterKey: nil,
                    textStatus: "在家",
                    status: .home
                ),
                onboarding: nil,
                serverTime: base.serverTime
            )
        )

        XCTAssertEqual(store.snapshot?.spirit?.stage, .awake)
        XCTAssertEqual(store.snapshot?.room?.stageImageKey, "awake_image")
    }

    func testSameVersionTombstoneDropsRoomMemoryAndCitation() throws {
        let base = try makeOnboardingSnapshot(version: 12)
        let memory = MemoryDraftFixtures.preference
        store.replace(with: snapshot(base, memories: [memory], version: 12))

        try store.apply(
            SessionPatch(
                snapshotVersion: 12,
                spirit: nil,
                preferences: nil,
                room: nil,
                onboarding: nil,
                memoryTombstones: [MemoryTombstone(id: memory.id, deletedAt: memory.createdAt)],
                serverTime: nil
            )
        )

        XCTAssertTrue(store.unavailableMemoryIDs.contains(memory.id))
        XCTAssertFalse(store.snapshot?.latestMemories.contains(where: { $0.id == memory.id }) ?? true)
        let spirit = try XCTUnwrap(store.snapshot?.spirit)
        let menu = RoomMoreMenuRules.make(
            spirit: spirit,
            latestMemories: store.snapshot?.latestMemories ?? [],
        )
        let memoryRow = menu.rows.first { $0.destination == .memory }
        XCTAssertFalse(memoryRow?.subtitle.contains(memory.summary) ?? true)

        try store.apply(
            SessionPatch(
                snapshotVersion: 12,
                spirit: nil,
                preferences: nil,
                room: nil,
                onboarding: nil,
                memoriesUpsert: [memory],
                serverTime: nil
            )
        )
        XCTAssertFalse(store.unavailableMemoryIDs.contains(memory.id))
        XCTAssertTrue(store.snapshot?.latestMemories.contains(where: { $0.id == memory.id }) ?? false)

        let sealed = MemorySummary(
            id: memory.id,
            type: memory.type,
            summary: memory.summary,
            status: "sealed",
            createdAt: memory.createdAt,
            version: memory.version + 1,
            tags: memory.tags,
            salience: memory.salience,
            confidence: memory.confidence
        )
        try store.apply(
            SessionPatch(
                snapshotVersion: 12,
                spirit: nil,
                preferences: nil,
                room: nil,
                onboarding: nil,
                memoriesUpsert: [sealed],
                serverTime: nil
            )
        )
        XCTAssertTrue(store.unavailableMemoryIDs.contains(memory.id))
        XCTAssertFalse(store.snapshot?.latestMemories.contains(where: { $0.id == memory.id }) ?? true)
    }

    func testApplySameVersionPatchStillMerges() throws {
        let base = try makeOnboardingSnapshot(version: 12)
        store.replace(with: base)

        let patch = SessionPatch(
            snapshotVersion: 12,
            spirit: nil,
            preferences: nil,
            room: nil,
            onboarding: OnboardingState(
                required: true,
                step: 4,
                totalSteps: 5,
                completedAt: nil
            ),
            serverTime: nil
        )

        try store.apply(patch)

        XCTAssertEqual(store.snapshot?.snapshotVersion, 12)
        XCTAssertEqual(store.snapshot?.onboarding.step, 4)
        XCTAssertEqual(store.snapshot?.room?.stageImageKey, "whelp_image")
        XCTAssertFalse(store.needsBootstrapRefresh)
    }

    func testApplyStalePatchIsRejectedAndRequestsRefresh() throws {
        let base = try makeOnboardingSnapshot(version: 12)
        store.replace(with: base)

        let stalePatch = SessionPatch(
            snapshotVersion: 11,
            spirit: nil,
            preferences: nil,
            room: RoomSnapshot(
                stageImageKey: "awake_image",
                letterKey: nil,
                textStatus: "被改掉",
                status: .away
            ),
            onboarding: OnboardingState(
                required: true,
                step: 1,
                totalSteps: 5,
                completedAt: nil
            ),
            serverTime: nil
        )

        XCTAssertThrowsError(try store.apply(stalePatch)) { error in
            XCTAssertEqual(
                error as? SessionStoreError,
                .stalePatch(currentVersion: 12, patchVersion: 11)
            )
        }

        XCTAssertTrue(store.needsBootstrapRefresh)
        XCTAssertEqual(store.snapshot?.snapshotVersion, 12)
        XCTAssertEqual(store.snapshot?.onboarding.step, 0)
        XCTAssertNotEqual(store.snapshot?.room?.textStatus, "被改掉")
        XCTAssertEqual(store.snapshot?.room?.stageImageKey, base.room?.stageImageKey)
    }

    func testChatPatchReplacesRoom() throws {
        let base = try makeOnboardingSnapshot(version: 12)
        store.replace(with: base)
        let existing = try XCTUnwrap(base.spirit)
        let incoming = Spirit(
            id: existing.id,
            userID: existing.userID,
            name: existing.name,
            egg: existing.egg,
            inviteCode: existing.inviteCode,
            stage: existing.stage,
            status: .away,
            preferences: existing.preferences,
            awayUntil: existing.awayUntil,
            studyUntil: existing.studyUntil,
            lastInteractAt: existing.lastInteractAt,
            createdAt: existing.createdAt,
            updatedAt: existing.updatedAt,
            version: existing.version + 1
        )

        try store.apply(
            SessionPatch(
                snapshotVersion: 13,
                spirit: incoming,
                preferences: nil,
                room: RoomSnapshot(
                    stageImageKey: "formed_image",
                    letterKey: nil,
                    textStatus: "home",
                    status: .home
                ),
                onboarding: nil,
                serverTime: nil
            )
        )

        XCTAssertEqual(store.snapshot?.room?.stageImageKey, "formed_image")
        XCTAssertEqual(store.snapshot?.room?.status, .home)
    }

    func testApplyPatchWithoutSnapshotFails() {
        let patch = SessionPatch(
            snapshotVersion: 1,
            spirit: nil,
            preferences: nil,
            room: nil,
            onboarding: nil,
            serverTime: nil
        )

        XCTAssertThrowsError(try store.apply(patch)) { error in
            XCTAssertEqual(error as? SessionStoreError, .missingSnapshot)
        }
    }

    func testClearRemovesSnapshot() throws {
        store.replace(with: try makeOnboardingSnapshot(version: 12))

        store.clear()

        XCTAssertNil(store.snapshot)
        XCTAssertFalse(store.needsBootstrapRefresh)
    }

    func testApplyPreferencesOnlyPatchUpdatesExistingSpirit() throws {
        let base = try makeOnboardingSnapshot(version: 12)
        store.replace(with: base)

        let patch = SessionPatch(
            snapshotVersion: 13,
            spirit: nil,
            preferences: SpiritPreferences(
                ttsOn: true,
                pushOn: true,
                visitOn: false,
                dndStart: "22:00",
                dndEnd: "07:00",
                timezone: "Asia/Shanghai",
                defaultCity: "上海",
                locationWeatherOn: true,
                remoteSearchOn: false
            ),
            room: nil,
            onboarding: nil,
            serverTime: nil
        )

        try store.apply(patch)

        XCTAssertEqual(store.snapshot?.spirit?.preferences.ttsOn, true)
        XCTAssertEqual(store.snapshot?.spirit?.preferences.visitOn, false)
        XCTAssertEqual(store.snapshot?.snapshotVersion, 13)
    }

    func testApplyPatchMergesQuotasByCapabilityAndKeepsOmittedRows() throws {
        let base = try makeOnboardingSnapshot(version: 12)
        store.replace(with: base)
        let existingChat = QuotaEntry(
            capability: .chat,
            used: 4,
            limit: 100,
            resetAt: Date(timeIntervalSince1970: 1_778_000_000)
        )
        store.replace(
            with: BootstrapSnapshot(
                schemaVersion: base.schemaVersion,
                snapshotVersion: base.snapshotVersion,
                apiVersion: base.apiVersion,
                spirit: base.spirit,
                room: base.room,
                onboarding: base.onboarding,
                latestMemories: base.latestMemories,
                unreadPostcards: base.unreadPostcards,
                quotas: [
                    existingChat,
                    QuotaEntry(
                        capability: .visit,
                        used: 0,
                        limit: 3,
                        resetAt: Date(timeIntervalSince1970: 1_778_000_000)
                    ),
                ],
                featureFlags: base.featureFlags,
                serverTime: base.serverTime
            )
        )

        let patch = SessionPatch(
            snapshotVersion: 13,
            spirit: nil,
            preferences: nil,
            room: nil,
            onboarding: nil,
            quotas: [
                QuotaEntry(
                    capability: .visit,
                    used: 1,
                    limit: 3,
                    resetAt: Date(timeIntervalSince1970: 1_778_000_000)
                )
            ],
            serverTime: nil
        )

        try store.apply(patch)

        XCTAssertNil(store.snapshot?.quotas.first { $0.capability == .chat })
        XCTAssertEqual(store.snapshot?.quotas.first { $0.capability == .visit }?.used, 1)
        XCTAssertEqual(store.snapshot?.quotas.count, 1)
        XCTAssertEqual(store.snapshot?.room?.stageImageKey, "whelp_image")
    }

    func testApplyOmittedOrEmptyQuotasKeepPreviousRows() throws {
        let base = try makeOnboardingSnapshot(version: 12)
        let withFood = BootstrapSnapshot(
            schemaVersion: base.schemaVersion,
            snapshotVersion: base.snapshotVersion,
            apiVersion: base.apiVersion,
            spirit: base.spirit,
            room: base.room,
            onboarding: base.onboarding,
            latestMemories: base.latestMemories,
            unreadPostcards: base.unreadPostcards,
            quotas: [
                QuotaEntry(
                    capability: .visit,
                    used: 2,
                    limit: 3,
                    resetAt: Date(timeIntervalSince1970: 1_778_000_000)
                )
            ],
            featureFlags: base.featureFlags,
            serverTime: base.serverTime
        )
        store.replace(with: withFood)

        try store.apply(
            SessionPatch(
                snapshotVersion: 12,
                spirit: nil,
                preferences: nil,
                room: nil,
                onboarding: nil,
                quotas: nil,
                serverTime: nil
            )
        )
        XCTAssertEqual(store.snapshot?.quotas.first?.used, 2)

        try store.apply(
            SessionPatch(
                snapshotVersion: 12,
                spirit: nil,
                preferences: nil,
                room: nil,
                onboarding: nil,
                quotas: [],
                serverTime: nil
            )
        )
        XCTAssertTrue(store.snapshot?.quotas.isEmpty ?? false)
        XCTAssertEqual(store.snapshot?.room?.stageImageKey, "whelp_image")
    }

    func testSpiritPatchWithoutPreferencesKeepsExistingPreferences() throws {
        let base = try makeOnboardingSnapshot(version: 12)
        store.replace(with: base)
        var spirit = try XCTUnwrap(store.snapshot?.spirit)
        spirit.preferences = SpiritPreferences(
            ttsOn: true,
            pushOn: false,
            visitOn: false,
            dndStart: "23:00",
            dndEnd: "08:00",
            timezone: "Asia/Shanghai",
            defaultCity: "上海",
            locationWeatherOn: false,
            remoteSearchOn: true
        )
        store.replace(
            with: BootstrapSnapshot(
                schemaVersion: base.schemaVersion,
                snapshotVersion: base.snapshotVersion,
                apiVersion: base.apiVersion,
                spirit: spirit,
                room: base.room,
                onboarding: base.onboarding,
                latestMemories: base.latestMemories,
                unreadPostcards: base.unreadPostcards,
                quotas: base.quotas,
                featureFlags: base.featureFlags,
                serverTime: base.serverTime
            )
        )

        var patched = spirit
        patched.name = "改名"
        patched.preferences = SpiritPreferences(
            ttsOn: false,
            pushOn: false,
            visitOn: true,
            dndStart: "23:00",
            dndEnd: "08:00",
            timezone: "Asia/Shanghai",
            defaultCity: nil,
            locationWeatherOn: false,
            remoteSearchOn: true
        )
        try store.apply(
            SessionPatch(
                snapshotVersion: 13,
                spirit: patched,
                preferences: nil,
                room: nil,
                onboarding: nil,
                serverTime: nil
            )
        )

        XCTAssertEqual(store.snapshot?.spirit?.name, "改名")
        XCTAssertEqual(store.snapshot?.spirit?.preferences.ttsOn, true)
        XCTAssertEqual(store.snapshot?.spirit?.preferences.visitOn, false)
        XCTAssertEqual(store.snapshot?.room?.stageImageKey, base.room?.stageImageKey)
    }

    private func youngerRoom() -> RoomSnapshot {
        RoomSnapshot(
            stageImageKey: "whelp_image",
            letterKey: nil,
            textStatus: "在家",
            status: .home
        )
    }

    private func formedSnapshot(
        _ base: BootstrapSnapshot,
        spirit: Spirit,
        memories: [MemorySummary],
        version: Int
    ) -> BootstrapSnapshot {
        BootstrapSnapshot(
            schemaVersion: base.schemaVersion,
            snapshotVersion: version,
            apiVersion: base.apiVersion,
            spirit: spirit,
            room: RoomSnapshot(
                stageImageKey: "formed_image",
                letterKey: base.room?.letterKey,
                textStatus: base.room?.textStatus ?? "在家",
                status: base.room?.status ?? .home
            ),
            onboarding: base.onboarding,
            latestMemories: memories,
            unreadPostcards: base.unreadPostcards,
            quotas: base.quotas,
            featureFlags: base.featureFlags,
            serverTime: base.serverTime
        )
    }

    private func snapshot(_ base: BootstrapSnapshot, memories: [MemorySummary], version: Int) -> BootstrapSnapshot {
        BootstrapSnapshot(
            schemaVersion: base.schemaVersion,
            snapshotVersion: version,
            apiVersion: base.apiVersion,
            spirit: base.spirit,
            room: base.room,
            onboarding: base.onboarding,
            latestMemories: memories,
            unreadPostcards: base.unreadPostcards,
            quotas: base.quotas,
            featureFlags: base.featureFlags,
            serverTime: base.serverTime
        )
    }

    private func makeOnboardingSnapshot(version: Int) throws -> BootstrapSnapshot {
        let envelope: APIEnvelope<BootstrapDataDTO> = try APIDecoding.makeJSONDecoder().decode(
            APIEnvelope<BootstrapDataDTO>.self,
            from: Data(BootstrapDraftFixtures.onboardingUserEnvelope.utf8)
        )
        var snapshot = try BootstrapMapper.map(try XCTUnwrap(envelope.data), serverTime: envelope.serverTime)
        snapshot = BootstrapSnapshot(
            schemaVersion: snapshot.schemaVersion,
            snapshotVersion: version,
            apiVersion: snapshot.apiVersion,
            spirit: snapshot.spirit,
            room: snapshot.room,
            onboarding: snapshot.onboarding,
            latestMemories: snapshot.latestMemories,
            unreadPostcards: snapshot.unreadPostcards,
            quotas: snapshot.quotas,
            featureFlags: snapshot.featureFlags,
            serverTime: snapshot.serverTime
        )
        return snapshot
    }
}
