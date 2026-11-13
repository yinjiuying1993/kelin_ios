import XCTest
@testable import Kelin

final class V3CraftAskDTOTests: XCTestCase {
    private let decoder = APIDecoding.makeJSONDecoder()

    func testCraftSkillListPageDecodes() throws {
        let json = """
        {
          "total_points": 320,
          "items": [
            {
              "id": "00000000-0000-4000-8000-0000000000c1",
              "title": "泡茶",
              "visibility": "public",
              "points": 120,
              "rank_name": "搭手帮工",
              "points_to_next": 180,
              "at_max_rank": false,
              "updated_at": "2026-11-03T02:00:00Z"
            }
          ],
          "next_cursor": null,
          "has_more": false
        }
        """
        let page = try decoder.decode(CraftSkillListPageDTO.self, from: Data(json.utf8))
        XCTAssertEqual(page.totalPoints, 320)
        XCTAssertEqual(page.items.count, 1)
        XCTAssertEqual(page.items[0].title, "泡茶")
        XCTAssertFalse(page.hasMore)
    }

    func testCraftSkillListPageRejectsUnknownKey() {
        let json = """
        {
          "total_points": 0,
          "items": [],
          "next_cursor": null,
          "has_more": false,
          "unexpected": true
        }
        """
        XCTAssertThrowsError(
            try decoder.decode(CraftSkillListPageDTO.self, from: Data(json.utf8))
        )
    }

    func testAskSubmitQuestionResultDecodes() throws {
        let json = """
        {
          "matched": true,
          "question": {
            "id": "00000000-0000-4000-8000-0000000000a1",
            "question": "茶叶用多少度的水",
            "spirit_name": "雾生",
            "official": false,
            "rank_name": "门边学徒",
            "rated": false,
            "rating": null,
            "turns": [
              { "role": "user", "text": "茶叶用多少度的水" },
              { "role": "spirit", "text": "先烧开，再放凉到大约八十度。" }
            ]
          }
        }
        """
        let result = try decoder.decode(AskSubmitQuestionResultDTO.self, from: Data(json.utf8))
        XCTAssertTrue(result.matched)
        XCTAssertEqual(result.question?.spiritName, "雾生")
        XCTAssertEqual(result.question?.turns?.count, 2)
    }

    func testAskQuestionRecordDecodesSpiritID() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000a1",
          "question": "茶叶用多少度的水",
          "spirit_name": "雾生",
          "spirit_id": "00000000-0000-4000-8000-0000000000a8",
          "official": false,
          "rank_name": null,
          "rated": false,
          "rating": null
        }
        """
        let dto = try decoder.decode(AskQuestionRecordDTO.self, from: Data(json.utf8))
        XCTAssertEqual(dto.spiritID?.uuidString.lowercased(), "00000000-0000-4000-8000-0000000000a8")
    }

    func testAskQuestionRecordDecodesSkillTitle() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000a1",
          "question": "茶叶用多少度的水",
          "spirit_name": "雾生",
          "official": false,
          "rank_name": "门边学徒",
          "skill_title": "茶室品茗冲泡手记",
          "rated": false,
          "rating": null
        }
        """
        let dto = try decoder.decode(AskQuestionRecordDTO.self, from: Data(json.utf8))
        let record = AskMapper.mapQuestionRecord(dto)
        let recent = AskPresentationRules.mapRecentRecord(record)
        XCTAssertEqual(dto.skillTitle, "茶室品茗冲泡手记")
        XCTAssertEqual(recent.skillTitle, "茶室品茗冲泡手记")
    }

    func testAskQuestionRecordRejectsUnknownKey() {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000a1",
          "question": "茶叶用多少度的水",
          "spirit_name": "雾生",
          "rank_name": null,
          "rated": false,
          "rating": null,
          "slug": "must-not-exist"
        }
        """
        XCTAssertThrowsError(
            try decoder.decode(AskQuestionRecordDTO.self, from: Data(json.utf8))
        )
    }

    func testSpiritPublicProfileDecodes() throws {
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
        let profile = try decoder.decode(SpiritPublicProfileDTO.self, from: Data(json.utf8))
        XCTAssertEqual(profile.skills.count, 2)
        XCTAssertNil(profile.skills[1].rankName)
    }

    func testCraftSkillDeleteEndpointCarriesBody() throws {
        let craftID = UUID(uuidString: "00000000-0000-4000-8000-0000000000c1")!
        let body = try APIDecoding.encodeBody(CraftSkillClientIDRequestDTO(clientID: UUID()))
        let endpoint = APIEndpoint.craftSkillDelete(craftID: craftID, body: body)
        XCTAssertEqual(endpoint.method, .delete)
        XCTAssertEqual(endpoint.body, body)
        XCTAssertEqual(endpoint.path, "/craft/skills/00000000-0000-4000-8000-0000000000c1")
    }
}
