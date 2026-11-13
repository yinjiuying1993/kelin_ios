import XCTest
@testable import Kelin

final class V3T15Tests: XCTestCase {
    private let decoder = APIDecoding.makeJSONDecoder()
    private let spiritID = UUID(uuidString: "00000000-0000-4000-8000-0000000000a8")!

    func testSpiritPublicProfileMapperUsesContractFieldsOnly() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000a8",
          "name": "雾生",
          "help_count": 2,
          "skills": [
            { "title": "泡茶", "rank_name": "门边学徒" },
            { "title": "温杯", "rank_name": null }
          ]
        }
        """
        let dto = try decoder.decode(SpiritPublicProfileDTO.self, from: Data(json.utf8))
        let profile = AskMapper.mapSpiritPublicProfile(dto)
        let presentation = AskMapper.presentationProfile(profile)
        XCTAssertEqual(presentation.name, "雾生")
        XCTAssertEqual(presentation.helpCount, 2)
        XCTAssertEqual(presentation.publicSkills.count, 2)
        XCTAssertTrue(presentation.publicSkills.allSatisfy { $0.summary.isEmpty })
        XCTAssertNil(presentation.avatarURL)
    }

    func testPublicDetailUsesDisplayNameAndAvatar() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000a8",
          "name": "雾生",
          "display_name": "小名",
          "avatar_url": "https://kelin.invalid/spirit-avatar/default-1",
          "help_count": 2,
          "invite_code": "SHOULD-NOT-SURFACE",
          "stage": "awake",
          "companion_days": 9,
          "skills": [
            { "title": "泡茶", "rank_name": "门边学徒" }
          ]
        }
        """
        let dto = try decoder.decode(SpiritPublicProfileDTO.self, from: Data(json.utf8))
        let presentation = AskMapper.presentationProfile(AskMapper.mapSpiritPublicProfile(dto))
        XCTAssertEqual(presentation.name, "小名")
        XCTAssertEqual(presentation.avatarURL, "https://kelin.invalid/spirit-avatar/default-1")
        XCTAssertEqual(presentation.publicSkills.map(\.title), ["泡茶"])
        XCTAssertEqual(presentation.publicSkills.map(\.rankTitle), ["门边学徒"])
        XCTAssertTrue(presentation.publicSkills.allSatisfy { $0.summary.isEmpty })
    }

    func testAskRecordWithoutOfficialDecodesAsNotOfficial() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000a1",
          "question": "茶叶用多少度的水",
          "spirit_name": "雾生",
          "spirit_id": "00000000-0000-4000-8000-0000000000a8",
          "rank_name": "门边学徒",
          "skill_title": "茶室品茗冲泡手记",
          "rated": false,
          "rating": null
        }
        """
        let record = AskMapper.mapQuestionRecord(
            try decoder.decode(AskQuestionRecordDTO.self, from: Data(json.utf8))
        )
        XCTAssertFalse(record.official)
        XCTAssertTrue(
            AskPresentationRules.showsSpiritChatButton(
                hasSpirit: true,
                viewerSpiritID: UUID(uuidString: "00000000-0000-4000-8000-0000000000b1"),
                profileSpiritID: record.spiritID?.uuidString,
                isOfficial: record.official
            )
        )
    }

    func testOfficialAskRecordHidesSpiritChat() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000a2",
          "question": "再问一次水温",
          "spirit_name": "官方精灵",
          "spirit_id": "00000000-0000-4000-8000-0000000000f2",
          "official": true,
          "rank_name": null,
          "skill_title": "万能应答",
          "rated": false,
          "rating": null
        }
        """
        let record = AskMapper.mapQuestionRecord(
            try decoder.decode(AskQuestionRecordDTO.self, from: Data(json.utf8))
        )
        let recent = AskPresentationRules.mapRecentRecord(record)
        XCTAssertTrue(record.official)
        XCTAssertTrue(recent.official)
        XCTAssertEqual(recent.spiritID, "00000000-0000-4000-8000-0000000000f2")
        XCTAssertFalse(
            AskPresentationRules.showsSpiritChatButton(
                hasSpirit: true,
                viewerSpiritID: UUID(),
                profileSpiritID: recent.spiritID,
                isOfficial: recent.official
            )
        )
    }

    func testSpiritDetailChatButtonOnlyForSomeoneElsesSpirit() {
        let mine = UUID(uuidString: "00000000-0000-4000-8000-0000000000a8")!
        let theirs = UUID(uuidString: "00000000-0000-4000-8000-0000000000b1")!
        XCTAssertTrue(
            AskPresentationRules.showsSpiritChatButton(
                hasSpirit: true,
                viewerSpiritID: mine,
                profileSpiritID: theirs.uuidString,
                isOfficial: false
            )
        )
        XCTAssertFalse(
            AskPresentationRules.showsSpiritChatButton(
                hasSpirit: true,
                viewerSpiritID: mine,
                profileSpiritID: mine.uuidString,
                isOfficial: false
            )
        )
        XCTAssertFalse(
            AskPresentationRules.showsSpiritChatButton(
                hasSpirit: false,
                viewerSpiritID: nil,
                profileSpiritID: theirs.uuidString,
                isOfficial: false
            )
        )
        XCTAssertFalse(
            AskPresentationRules.showsSpiritChatButton(
                hasSpirit: true,
                viewerSpiritID: mine,
                profileSpiritID: nil,
                isOfficial: false
            )
        )
    }

    @MainActor
    func testSpiritDetailViewModelLoadsMockProfile() async {
        let model = AskSpiritDetailViewModel(
            spiritID: spiritID.uuidString,
            askService: MockAskService(),
            usesRemoteAPI: false,
            isOffline: false
        )
        await model.load()
        XCTAssertEqual(model.profile?.name, String(localized: "雾生"))
        XCTAssertEqual(model.profile?.helpCount, 2)
    }

    func testMockAskServiceReturnsEmptySkillsProfile() async throws {
        let service = MockAskService()
        let paperID = AskSpiritPublicID.mockID(forSpiritName: String(localized: "素纸"))
        let profile = try await service.fetchSpiritPublicProfile(spiritID: paperID)
        XCTAssertEqual(profile.name, String(localized: "素纸"))
        XCTAssertTrue(profile.skills.isEmpty)
    }

    func testDetailMapperCarriesSpiritPublicID() {
        let record = AskQuestionRecord(
            id: UUID(),
            question: "问",
            spiritName: "雾生",
            spiritID: spiritID,
            rankName: "门边学徒",
            rated: false,
            rating: nil,
            turns: [
                AskTurn(role: "user", text: "问"),
                AskTurn(role: "spirit", text: "答"),
            ]
        )
        let detail = AskMapper.mapDetailContent(record)
        let spiritTurn = detail.turns.compactMap { turn -> AskDetailSpiritTurn? in
            if case let .spirit(spirit) = turn { return spirit }
            return nil
        }.first
        XCTAssertEqual(spiritTurn?.spiritPublicID, spiritID)
    }
}
