import XCTest
@testable import Kelin

final class V3T05Tests: XCTestCase {
    private let decoder = APIDecoding.makeJSONDecoder()

    func testNormalizedPayloadParsesKeywordsAndLinks() throws {
        let draft = TeachSkillDraft(
            title: "  泡茶  ",
            keywords: "水温\n\n闷泡",
            detail: "先烧水。",
            referenceLinks: "https://a.example\nhttps://b.example"
        )
        let payload = try TeachSkillWriteRules.normalizedPayload(from: draft)
        XCTAssertEqual(payload.title, "泡茶")
        XCTAssertEqual(payload.keywords, ["水温", "闷泡"])
        XCTAssertEqual(payload.referenceLinks.count, 2)
        XCTAssertEqual(payload.description, "先烧水。")
    }

    func testEmptyTitleThrowsInvalidInputField() {
        let draft = TeachSkillDraft.empty
        XCTAssertThrowsError(try TeachSkillWriteRules.normalizedPayload(from: draft)) { error in
            XCTAssertEqual(error as? AppError, .invalidInput(craftFieldKey: "title"))
        }
    }

    func testCreateSkillResponseMapsToDetailContent() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000c1",
          "title": "泡茶",
          "visibility": "public",
          "points": 0,
          "rank_name": null,
          "points_to_next": 1,
          "at_max_rank": false,
          "updated_at": "2026-11-03T02:00:00Z",
          "keywords": ["水温"],
          "description": "先烧水。",
          "reference_links": []
        }
        """
        let dto = try decoder.decode(CraftSkillDetailDTO.self, from: Data(json.utf8))
        let detail = CraftMapper.mapDetail(dto)
        XCTAssertEqual(detail.skill.title, "泡茶")
        XCTAssertEqual(detail.keywords, ["水温"])
        XCTAssertEqual(detail.teachingNotes, "先烧水。")
        XCTAssertTrue(detail.skill.isPublic)
    }

    @MainActor
    func testSubmitHighlightsFieldOnServerInvalidInput() async {
        let service = RejectTitleCraftService()
        let model = TeachSkillViewModel(
            craftService: service,
            clientIDs: V3ClientIDStore(localStore: LocalStore(modelContainer: try! KelinModelContainerFactory.makeInMemoryContainer())),
            accountUserID: { UUID() },
            usesRemoteAPI: true,
            isOffline: false
        )
        model.draft = TeachSkillDraft(
            title: "有效标题",
            keywords: "关键词",
            detail: "有效正文",
            referenceLinks: ""
        )
        await model.submit(onSuccess: { _ in })
        XCTAssertEqual(model.submitError, .invalidInput(craftFieldKey: "keywords"))
        XCTAssertEqual(model.highlightedField, .keywords)
    }
}

private actor RejectTitleCraftService: CraftServiceProtocol {
    func listSkills(cursor: String?) async throws -> CraftSkillPage {
        throw AppError.notFound
    }

    func createSkill(
        clientID: UUID,
        title: String,
        keywords: [String],
        description: String,
        referenceLinks: [String]
    ) async throws -> CraftSkillDetailContent {
        _ = clientID
        _ = title
        _ = description
        _ = referenceLinks
        throw AppError.invalidInput(craftFieldKey: "keywords")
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
