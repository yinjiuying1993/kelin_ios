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
            ["记忆", "足迹", "设置"]
        )
        XCTAssertEqual(RoomMoreMenuModel.drawerWidth, 292)
    }

    func testEmptyStatesDoNotInventProgress() {
        let model = RoomMoreMenuRules.make(
            spirit: sampleSpirit(),
            latestMemories: [],
        )

        XCTAssertEqual(model.rows.map(\.title), ["记忆", "足迹", "设置"])
        XCTAssertEqual(model.rows[0].subtitle, "还没有刻痕")
        XCTAssertFalse(model.rows[0].showsIndicator)
        XCTAssertEqual(model.rows[1].subtitle, "来访与留言")
        XCTAssertEqual(model.rows[2].subtitle, "通知 · 播报 · 数据管理")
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
        XCTAssertEqual(model.rows[2].subtitle, "通知 · 播报 · 数据管理")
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
