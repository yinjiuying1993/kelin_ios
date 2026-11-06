import XCTest
@testable import Kelin

final class V3T04Tests: XCTestCase {
    private let decoder = APIDecoding.makeJSONDecoder()

    func testRedeemGapUsesTotalPointsNotSkillPointsToNext() {
        XCTAssertEqual(CraftPresentationRules.redeemGap(totalPoints: 320), 680)
        XCTAssertEqual(CraftPresentationRules.redeemGap(totalPoints: 1000), 0)
        XCTAssertEqual(CraftPresentationRules.redeemGap(totalPoints: 1200), 0)
        let treasury = CraftPresentationRules.treasury(totalPoints: 0)
        XCTAssertEqual(treasury.points, 0)
        XCTAssertEqual(treasury.redeemGap, 1000)
    }

    func testMapperUsesTotalPointsAndMapsItemFields() throws {
        let json = """
        {
          "total_points": 50,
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
          "next_cursor": "abc",
          "has_more": true
        }
        """
        let dto = try decoder.decode(CraftSkillListPageDTO.self, from: Data(json.utf8))
        let page = try CraftMapper.mapPage(dto, now: Date(timeIntervalSince1970: 1_792_108_800))
        XCTAssertEqual(page.totalPoints, 50)
        XCTAssertEqual(page.board.treasury.redeemGap, 950)
        XCTAssertEqual(page.skills.count, 1)
        XCTAssertEqual(page.skills[0].id, "00000000-0000-4000-8000-0000000000c1")
        XCTAssertTrue(page.skills[0].isPublic)
        XCTAssertEqual(page.nextCursor, "abc")
        XCTAssertTrue(page.hasMore)
    }

    func testInvalidCursorRetriesOnceThenSurfacesError() async {
        let service = InvalidCursorCraftService()
        let model = CraftViewModel(
            craftService: service,
            isOffline: false,
            hasSpirit: { true }
        )
        await model.loadInitial()
        XCTAssertEqual(service.listCalls, 2)
        XCTAssertEqual(model.loadError, .invalidCursor)
        XCTAssertTrue(model.board.skills.isEmpty)
        XCTAssertEqual(model.board.treasury.points, 0)
    }
}

private actor InvalidCursorCraftService: CraftServiceProtocol {
    private(set) var listCalls = 0

    func listSkills(cursor: String?) async throws -> CraftSkillPage {
        listCalls += 1
        throw AppError.invalidCursor
    }

    func createSkill(
        clientID: UUID,
        title: String,
        keywords: [String],
        description: String,
        referenceLinks: [String]
    ) async throws -> CraftSkillDetailContent {
        throw AppError.notFound
    }

    func startSelfTest(craftID: UUID) async throws -> CraftSelfTestSession {
        _ = craftID
        throw AppError.notFound
    }

    func sendSelfTestTurn(ticket: UUID, text: String) async throws -> String {
        _ = ticket
        _ = text
        throw AppError.notFound
    }

    func fetchSkill(craftID: UUID) async throws -> CraftSkillDetailContent {
        throw AppError.notFound
    }

    func updateSkill(
        craftID: UUID,
        clientID: UUID,
        title: String,
        keywords: [String],
        description: String,
        referenceLinks: [String]
    ) async throws -> CraftSkillDetailContent {
        throw AppError.notFound
    }

    func setSkillVisibility(
        craftID: UUID,
        clientID: UUID,
        isPublic: Bool
    ) async throws -> CraftSkillDetailContent {
        throw AppError.notFound
    }

    func deleteSkill(craftID: UUID, clientID: UUID) async throws {
        throw AppError.notFound
    }

    func fetchRedeemStatus() async throws -> CraftRedeemStatus {
        throw AppError.notFound
    }
}
