import XCTest
@testable import Kelin

final class V3T12Tests: XCTestCase {
    private let decoder = APIDecoding.makeJSONDecoder()

    func testRecentEndpointUsesLiteralRecentPath() {
        let endpoint = APIEndpoint.askRecentQuestions()
        XCTAssertEqual(endpoint.method, .get)
        XCTAssertTrue(endpoint.path.contains("/ask/questions/recent"))
        XCTAssertFalse(endpoint.path.hasSuffix("/recent/recent"))
    }

    func testListPageMapsItemsWithoutTurns() throws {
        let json = """
        {
          "items": [
            {
              "id": "00000000-0000-4000-8000-0000000000a1",
              "question": "茶叶用多少度的水",
              "spirit_name": "雾生",
              "official": false,
              "rank_name": "门边学徒",
              "rated": false,
              "rating": null
            }
          ],
          "next_cursor": null,
          "has_more": false
        }
        """
        let dto = try decoder.decode(AskQuestionListPageDTO.self, from: Data(json.utf8))
        let page = AskMapper.mapListPage(dto)
        XCTAssertEqual(page.items.count, 1)
        XCTAssertTrue(page.items[0].turns.isEmpty)
    }

    func testApiViewMapsHistoryFilters() {
        XCTAssertEqual(AskPresentationRules.apiView(for: .all), "all")
        XCTAssertEqual(AskPresentationRules.apiView(for: .reviewed), "rated")
        XCTAssertEqual(AskPresentationRules.apiView(for: .pending), "unrated")
    }

    @MainActor
    func testSetFilterReloadsFromFirstPage() async {
        let service = PagingAskService()
        let model = AskAllQuestionsViewModel(
            askService: service,
            isOffline: false,
            usesRemoteAPI: true
        )
        await model.loadInitial()
        XCTAssertEqual(await service.lastView, "all")
        await model.setFilter(.pending)
        XCTAssertEqual(await service.lastView, "unrated")
        XCTAssertEqual(await service.lastCursor, nil)
    }
}

private actor PagingAskService: AskServiceProtocol {
    private(set) var lastView: String?
    private(set) var lastCursor: String?

    func submitQuestion(clientID: UUID, text: String) async throws -> AskSubmitQuestionResult {
        throw AppError.notFound
    }

    func fetchRecentQuestions() async throws -> [AskQuestionRecord] {
        []
    }

    func listQuestions(view: String, cursor: String?) async throws -> AskQuestionListPage {
        lastView = view
        lastCursor = cursor
        return AskQuestionListPage(items: [], nextCursor: nil, hasMore: false)
    }

    func fetchQuestion(questionID: UUID) async throws -> AskQuestionRecord {
        _ = questionID
        throw AppError.notFound
    }

    func sendFollowUpTurn(questionID: UUID, clientID: UUID, text: String) async throws -> String {
        _ = questionID
        _ = clientID
        _ = text
        throw AppError.notFound
    }

    func submitRating(questionID: UUID, clientID: UUID, rating: String) async throws -> String {
        _ = questionID
        _ = clientID
        _ = rating
        throw AppError.notFound
    }

    func fetchSpiritPublicProfile(spiritID: UUID) async throws -> SpiritPublicProfile {
        _ = spiritID
        throw AppError.notFound
    }
}
