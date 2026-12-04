import XCTest
@testable import Kelin

final class RoomMoreMenuTests: XCTestCase {
    func testDrawerKeepsFourDocumentDestinations() {
        let model = RoomMoreMenuRules.make(
            spirit: sampleSpirit(),
            latestMemories: [],
        )

        XCTAssertEqual(
            RoomMoreMenuRules.destinations(in: model),
            RoomHotspotRules.moreMenuDestinations
        )
        XCTAssertEqual(
            model.rows.map(\.title),
            ["记忆", "消息", "足迹", "设置"]
        )
        XCTAssertEqual(RoomMoreMenuModel.drawerWidth, 292)
    }

    func testEmptyStatesDoNotInventProgress() {
        let model = RoomMoreMenuRules.make(
            spirit: sampleSpirit(),
            latestMemories: [],
        )

        XCTAssertEqual(model.rows.map(\.title), ["记忆", "消息", "足迹", "设置"])
        XCTAssertEqual(model.rows[0].subtitle, "还没有刻痕")
        XCTAssertFalse(model.rows[0].showsIndicator)
        XCTAssertEqual(model.rows[1].subtitle, "和别的精灵说话")
        XCTAssertEqual(model.rows[2].subtitle, "来访与留言")
        XCTAssertEqual(model.rows[3].subtitle, "通知 · 播报 · 数据管理")
    }

    func testRowsUseSnapshotFacts() {
        let model = RoomMoreMenuRules.make(
            spirit: sampleSpirit(stage: .formed),
            latestMemories: [
                MemorySummary(
                    id: UUID(uuidString: "50000000-0000-4000-8000-000000000001")!,
                    type: "preference",
                    summary: "希望被叫阿年",
                    status: "active",
                    createdAt: Date(timeIntervalSince1970: 1_700_000_000)
                ),
                MemorySummary(
                    id: UUID(uuidString: "50000000-0000-4000-8000-000000000002")!,
                    type: "sight",
                    summary: "雨夜路灯",
                    status: "sealed",
                    createdAt: Date(timeIntervalSince1970: 1_700_000_100)
                ),
            ],
            now: Date(timeIntervalSince1970: 1_700_259_200),
            calendar: gmtCalendar
        )

        XCTAssertEqual(model.spiritName, "雾生")
        XCTAssertEqual(model.stageTitle, "成形期")
        XCTAssertEqual(model.inviteCode, "ABCD2345")
        XCTAssertEqual(model.companionDayText, "相伴第 4 天")
        XCTAssertEqual(model.rows[0].subtitle, "希望被叫阿年")
        XCTAssertTrue(model.rows[0].showsIndicator)
        XCTAssertEqual(model.rows[3].subtitle, "通知 · 播报 · 数据管理")
    }

    func testDirectoryUsesSavedDisplayNameAndAvatar() {
        let model = RoomMoreMenuRules.make(
            spirit: sampleSpirit(),
            latestMemories: [],
            displayName: "小名",
            avatarURL: "https://kelin.invalid/avatar.jpg"
        )

        XCTAssertEqual(model.spiritName, "小名")
        XCTAssertEqual(model.avatarURL, "https://kelin.invalid/avatar.jpg")
    }

    func testBlankDisplayNameKeepsOriginalName() {
        let model = RoomMoreMenuRules.make(
            spirit: sampleSpirit(),
            latestMemories: [],
            displayName: "  ",
            avatarURL: nil
        )

        XCTAssertEqual(model.spiritName, "雾生")
        XCTAssertNil(model.avatarURL)
    }

    private var gmtCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private func sampleSpirit(stage: SpiritStage = .whelp) -> Spirit {
        Spirit(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000101")!,
            userID: UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!,
            name: "雾生",
            egg: .warm,
            inviteCode: "ABCD2345",
            stage: stage,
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

@MainActor
final class RoomDirectoryTests: XCTestCase {
    func testDirectoryWaitsForTheSavedProfile() async {
        let service = DirectorySpiritService()
        let model = RoomViewModel(
            spirit: directorySpirit(),
            room: nil,
            isOffline: false,
            ownSpiritService: service
        )

        XCTAssertEqual(model.spiritName, "雾生")
        XCTAssertEqual(model.moreMenu.spiritName, "雾生")
        await service.setProfile(savedDirectoryProfile(nickname: nil))
        await model.reloadOwnSpiritChrome()
        XCTAssertEqual(model.spiritName, "雾生")
        XCTAssertEqual(model.moreMenu.spiritName, "雾生")
        XCTAssertEqual(model.moreMenu.avatarURL, "https://kelin.invalid/default.jpg")

        await service.setProfile(savedDirectoryProfile(nickname: "小名"))
        await model.reloadOwnSpiritChrome()
        XCTAssertEqual(model.spiritName, "雾生")
        XCTAssertEqual(model.moreMenu.spiritName, "小名")
    }

    func testDirectoryKeepsTheLastSavedNameWhenRefreshFails() async {
        let service = DirectorySpiritService()
        await service.setProfile(savedDirectoryProfile(nickname: "小名"))
        let model = RoomViewModel(
            spirit: directorySpirit(),
            room: nil,
            isOffline: false,
            ownSpiritService: service
        )
        await model.reloadOwnSpiritChrome()
        await service.failNext()
        await model.reloadOwnSpiritChrome()

        XCTAssertEqual(model.moreMenu.spiritName, "小名")
        XCTAssertEqual(model.spiritName, "雾生")
    }
}

private func directorySpirit() -> Spirit {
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

private func savedDirectoryProfile(nickname: String?) -> OwnSpiritProfile {
    OwnSpiritProfile(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000101")!,
        name: "雾生",
        nickname: nickname,
        avatarURL: "https://kelin.invalid/default.jpg",
        avatarIsDefault: nickname == nil,
        stage: "whelp",
        companionDays: 1,
        inviteCode: "ABCD2345",
        helpCount: 0,
        skills: []
    )
}

private actor DirectorySpiritService: OwnSpiritRemoteService {
    private var profile: OwnSpiritProfile?
    private var shouldFail = false

    func setProfile(_ profile: OwnSpiritProfile) {
        self.profile = profile
        shouldFail = false
    }

    func failNext() {
        shouldFail = true
    }

    func fetchMine() async throws -> OwnSpiritProfile {
        if shouldFail {
            shouldFail = false
            throw CancellationError()
        }
        guard let profile else { throw CancellationError() }
        return profile
    }

    func updateNickname(_ nickname: String) async throws -> OwnSpiritProfile {
        throw CancellationError()
    }

    func uploadAvatar(_ jpeg: Data) async throws -> OwnSpiritProfile {
        throw CancellationError()
    }

    func restoreDefaultAvatar() async throws -> OwnSpiritProfile {
        throw CancellationError()
    }
}
