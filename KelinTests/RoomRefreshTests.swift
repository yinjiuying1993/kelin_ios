import XCTest
@testable import Kelin

final class RoomRefreshRulesTests: XCTestCase {
    func testShouldCrossFadeWhenVisualContentChanges() {
        let home = sampleScene(status: .home, isOffline: false)
        let study = sampleScene(status: .study, isOffline: false)

        XCTAssertTrue(RoomRefreshRules.shouldCrossFade(from: home, to: study))
    }

    func testShouldNotCrossFadeWhenOnlyOfflineOverlayChanges() {
        let online = sampleScene(status: .away, isOffline: false)
        let offline = sampleScene(status: .away, isOffline: true)

        XCTAssertFalse(RoomRefreshRules.shouldCrossFade(from: online, to: offline))
        XCTAssertEqual(online.primaryState, offline.primaryState)
        XCTAssertNotEqual(online.isOffline, offline.isOffline)
    }

    func testForegroundRefreshDoesNotWaitForAnInterval() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let recent = now.addingTimeInterval(-30)

        XCTAssertTrue(RoomRefreshRules.shouldRefresh(lastRefreshAt: recent, now: now))
        XCTAssertTrue(RoomRefreshRules.shouldRefresh(lastRefreshAt: now, now: now))
        XCTAssertTrue(RoomRefreshRules.shouldRefresh(lastRefreshAt: nil, now: now))
    }

    private func sampleScene(status: SpiritStatus, isOffline: Bool) -> RoomSceneModel {
        RoomRules.makeScene(
            from: RoomRulesInput(
                spirit: sampleSpirit(status: status),
                room: sampleRoom(status: status),
                isOffline: isOffline
            )
        )
    }

    private func sampleSpirit(status: SpiritStatus) -> Spirit {
        Spirit(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000101")!,
            userID: UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!,
            name: "雾生",
            egg: .warm,
            inviteCode: "ABCD2345",
            stage: .whelp,
            status: status,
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

    private func sampleRoom(status: SpiritStatus) -> RoomSnapshot {
        RoomSnapshot(
            stageImageKey: "whelp_image",
            letterKey: nil,
            textStatus: "在家",
            status: status
        )
    }
}

@MainActor
final class RoomRefreshViewModelTests: XCTestCase {
    func testOfflineOverlayUpdatesWithoutCrossfade() {
        let viewModel = makeViewModel(status: .home, isOffline: false)

        let effect = viewModel.applySnapshotUpdate(
            spirit: makeSpirit(status: .home),
            room: makeRoom(),
            isOffline: true,
            animated: true
        )

        XCTAssertEqual(effect, .immediate)
        XCTAssertNil(viewModel.outgoingScene)
        XCTAssertEqual(viewModel.scene.primaryState, .home)
        XCTAssertTrue(viewModel.scene.isOffline)
        XCTAssertEqual(viewModel.scene.offlineBannerText, String(localized: "连不上，房间还在"))
    }

    func testVisualRefreshStartsCrossfadeAndKeepsPreviousSceneVisible() {
        let viewModel = makeViewModel(status: .home, isOffline: false)
        let previousIdentity = RoomRefreshRules.visualIdentity(for: viewModel.scene)

        let effect = viewModel.applySnapshotUpdate(
            spirit: makeSpirit(status: .study),
            room: makeRoom(),
            isOffline: false,
            animated: true
        )

        XCTAssertEqual(effect, .crossfade)
        XCTAssertNotNil(viewModel.outgoingScene)
        XCTAssertEqual(
            RoomRefreshRules.visualIdentity(for: viewModel.outgoingScene!),
            previousIdentity
        )
        XCTAssertEqual(viewModel.scene.primaryState, .study)
    }

    func testUnchangedSnapshotDoesNotClearScene() {
        let viewModel = makeViewModel(status: .home, isOffline: false)
        let before = viewModel.scene

        let effect = viewModel.applySnapshotUpdate(
            spirit: makeSpirit(status: .home),
            room: makeRoom(),
            isOffline: false,
            animated: true
        )

        XCTAssertEqual(effect, .unchanged)
        XCTAssertEqual(viewModel.scene, before)
    }

    private func makeViewModel(status: SpiritStatus, isOffline: Bool) -> RoomViewModel {
        RoomViewModel(
            spirit: makeSpirit(status: status),
            room: makeRoom(),
            isOffline: isOffline
        )
    }

    private func makeSpirit(status: SpiritStatus) -> Spirit {
        Spirit(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000101")!,
            userID: UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!,
            name: "雾生",
            egg: .warm,
            inviteCode: "ABCD2345",
            stage: .whelp,
            status: status,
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

    private func makeRoom() -> RoomSnapshot {
        RoomSnapshot(
            stageImageKey: "whelp_image",
            letterKey: nil,
            textStatus: "在家",
            status: .home
        )
    }
}
