import XCTest
@testable import Kelin

final class V3T03Tests: XCTestCase {
    func testHasSpiritReflectsSnapshot() {
        XCTAssertFalse(V3SpiritGateRules.hasSpirit(snapshot: nil))
        XCTAssertTrue(V3SpiritGateRules.hasSpirit(snapshot: Self.sampleSnapshot(withSpirit: true)))
        XCTAssertFalse(V3SpiritGateRules.hasSpirit(snapshot: Self.sampleSnapshot(withSpirit: false)))
    }

    func testRequireSpiritThrowsWhenMissing() {
        XCTAssertThrowsError(try V3SpiritGateRules.requireSpirit(snapshot: nil)) { error in
            XCTAssertEqual(error as? AppError, .notFound)
        }
    }

    func testListStateSeparatesSpiritRequiredFromEmptyList() {
        XCTAssertEqual(
            V3SpiritGateRules.listLoadState(hasSpirit: false, itemCount: 0, fetchError: nil),
            .spiritRequired
        )
        XCTAssertEqual(
            V3SpiritGateRules.listLoadState(hasSpirit: true, itemCount: 0, fetchError: nil),
            .empty
        )
        XCTAssertEqual(
            V3SpiritGateRules.listLoadState(hasSpirit: true, itemCount: 2, fetchError: nil),
            .content
        )
    }

    func testNotFoundWithoutSpiritIsSpiritRequiredNotEmptyList() {
        XCTAssertEqual(
            V3SpiritGateRules.listLoadState(hasSpirit: false, itemCount: nil, fetchError: .notFound),
            .spiritRequired
        )
        XCTAssertEqual(
            V3SpiritGateRules.listLoadState(hasSpirit: true, itemCount: nil, fetchError: .notFound),
            .failed(.notFound)
        )
    }

    private static func sampleSnapshot(withSpirit: Bool) -> BootstrapSnapshot {
        BootstrapSnapshot(
            schemaVersion: 2,
            snapshotVersion: 1,
            apiVersion: "v1",
            spirit: withSpirit ? sampleSpirit : nil,
            room: RoomSnapshot(
                stageImageKey: "room.stage.default",
                letterKey: nil,
                textStatus: "idle",
                status: .home
            ),
            onboarding: OnboardingState(required: false, step: 5, totalSteps: 5, completedAt: nil),
            latestMemories: [],
            unreadPostcards: [],
            quotas: [],
            featureFlags: FeatureFlags(remoteSearch: false),
            serverTime: Date(timeIntervalSince1970: 1_778_000_000)
        )
    }

    private static var sampleSpirit: Spirit {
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
}
