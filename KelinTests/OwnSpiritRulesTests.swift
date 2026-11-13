import XCTest
@testable import Kelin

final class OwnSpiritRulesTests: XCTestCase {
    func testEmptyNicknameFallsBackToOriginalName() {
        XCTAssertEqual(OwnSpiritRules.displayName(original: "娜美", nickname: "  "), "娜美")
        XCTAssertEqual(OwnSpiritRules.displayName(original: "娜美", nickname: "雾生"), "雾生")
    }

    func testNicknameStopsAtTwelveCharacters() {
        XCTAssertEqual(OwnSpiritRules.limitedNickname("一二三四五六七八九十甲乙"), "一二三四五六七八九十甲乙")
        XCTAssertEqual(OwnSpiritRules.limitedNickname("一二三四五六七八九十甲乙丙"), "一二三四五六七八九十甲乙")
    }

    func testSaveEnablesOnlyAfterAChange() {
        XCTAssertFalse(
            OwnSpiritRules.canSave(
                nickname: "娜美",
                savedNickname: "娜美",
                avatarJPEG: nil,
                savedAvatarJPEG: nil
            )
        )
        XCTAssertTrue(
            OwnSpiritRules.canSave(
                nickname: " ",
                savedNickname: "娜美",
                avatarJPEG: nil,
                savedAvatarJPEG: nil
            )
        )
        XCTAssertTrue(
            OwnSpiritRules.canSave(
                nickname: "娜美",
                savedNickname: "娜美",
                avatarJPEG: Data([1]),
                savedAvatarJPEG: nil
            )
        )
        XCTAssertFalse(
            OwnSpiritRules.canSave(
                nickname: "一二三四五六七八九十甲乙丙",
                savedNickname: "娜美",
                avatarJPEG: nil,
                savedAvatarJPEG: nil
            )
        )
    }

    func testCompanionDayCountsTheFirstDay() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let created = Date(timeIntervalSince1970: 1_700_000_000)
        let now = Date(timeIntervalSince1970: 1_700_259_200)
        XCTAssertEqual(
            OwnSpiritRules.companionDayText(createdAt: created, now: now, calendar: calendar),
            "相伴第 4 天"
        )
    }
}

@MainActor
final class OwnSpiritSaveTests: XCTestCase {
    func testThirteenCharactersDoesNotCallTheService() async {
        let service = RecordingOwnSpiritService()
        let model = OwnSpiritViewModel(spirit: ownSpiritSample(), remote: service, isOffline: false)
        model.setNickname("一二三四五六七八九十甲乙丙")
        model.save()
        let calls = await service.nicknameCalls
        XCTAssertEqual(calls, 0)
        XCTAssertFalse(model.statusIsSuccess)
    }

    func testFailedSaveKeepsThePreviousNickname() async {
        let service = RecordingOwnSpiritService()
        let model = OwnSpiritViewModel(spirit: ownSpiritSample(), remote: service, isOffline: false)
        model.setNickname("小名")
        model.save()
        try? await Task.sleep(nanoseconds: 100_000_000)
        let calls = await service.nicknameCalls
        XCTAssertEqual(calls, 1)
        XCTAssertEqual(model.shownName, "雾生")
        XCTAssertFalse(model.statusIsSuccess)
        XCTAssertEqual(model.statusMessage, "这次没有保存")
    }
}

private func ownSpiritSample() -> Spirit {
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
        version: 4
    )
}

private actor RecordingOwnSpiritService: OwnSpiritRemoteService {
    private(set) var nicknameCalls = 0

    func fetchMine() async throws -> OwnSpiritProfile {
        throw CancellationError()
    }

    func updateNickname(_ nickname: String) async throws -> OwnSpiritProfile {
        nicknameCalls += 1
        throw CancellationError()
    }

    func uploadAvatar(_ jpeg: Data) async throws -> OwnSpiritProfile {
        throw CancellationError()
    }

    func restoreDefaultAvatar() async throws -> OwnSpiritProfile {
        throw CancellationError()
    }
}
