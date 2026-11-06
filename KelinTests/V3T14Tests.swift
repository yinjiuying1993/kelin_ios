import XCTest
@testable import Kelin

final class V3T14Tests: XCTestCase {
    private let decoder = APIDecoding.makeJSONDecoder()
    private let questionID = UUID(uuidString: "00000000-0000-4000-8000-0000000000c1")!

    func testRatingResultDTOMapsContractValues() throws {
        let json = """
        {
          "question_id": "00000000-0000-4000-8000-0000000000c1",
          "rating": "满意"
        }
        """
        let dto = try decoder.decode(AskRatingResultDTO.self, from: Data(json.utf8))
        XCTAssertEqual(dto.questionID, questionID)
        XCTAssertEqual(dto.rating, "满意")
    }

    func testRatingChoiceUsesApiLabels() {
        XCTAssertEqual(AskRatingChoice.unsatisfied.apiRating, "不满意")
        XCTAssertEqual(AskRatingChoice.satisfied.apiRating, "满意")
        XCTAssertEqual(AskRatingChoice.verySatisfied.apiRating, "非常满意")
        XCTAssertEqual(AskRatingChoice(apiRating: "非常满意"), .verySatisfied)
    }

    @MainActor
    func testReviewViewModelSubmitLocksRating() async {
        let service = RatingAskService()
        let model = AskReviewViewModel(
            questionID: questionID.uuidString,
            askService: service,
            clientIDs: V3ClientIDStore(localStore: LocalStore(modelContainer: try! KelinModelContainerFactory.makeInMemoryContainer())),
            accountUserID: { UUID() },
            usesRemoteAPI: true,
            isOffline: false
        )
        await model.load()
        model.selection = .verySatisfied
        let success = await model.submit()
        XCTAssertTrue(success)
        XCTAssertEqual(model.lockedRating, "满意")
        XCTAssertEqual(model.selection, .satisfied)
    }

    func testMockAskServiceReturnsFirstRatingOnRepeat() async throws {
        let service = MockAskService()
        let clientID = UUID()
        let first = try await service.submitRating(
            questionID: questionID,
            clientID: clientID,
            rating: "满意"
        )
        let second = try await service.submitRating(
            questionID: questionID,
            clientID: UUID(),
            rating: "非常满意"
        )
        XCTAssertEqual(first, "满意")
        XCTAssertEqual(second, "满意")
    }
}

private actor RatingAskService: AskServiceProtocol {
    private var storedRating: String?

    func submitQuestion(clientID: UUID, text: String) async throws -> AskSubmitQuestionResult {
        throw AppError.notFound
    }

    func fetchRecentQuestions() async throws -> [AskQuestionRecord] {
        []
    }

    func listQuestions(view: String, cursor: String?) async throws -> AskQuestionListPage {
        AskQuestionListPage(items: [], nextCursor: nil, hasMore: false)
    }

    func fetchQuestion(questionID: UUID) async throws -> AskQuestionRecord {
        AskQuestionRecord(
            id: questionID,
            question: "评价测试",
            spiritName: "雾生",
            spiritID: UUID(uuidString: "00000000-0000-4000-8000-0000000000a8"),
            rankName: "门边学徒",
            rated: false,
            rating: nil,
            turns: []
        )
    }

    func sendFollowUpTurn(questionID: UUID, clientID: UUID, text: String) async throws -> String {
        throw AppError.notFound
    }

    func submitRating(questionID: UUID, clientID: UUID, rating: String) async throws -> String {
        _ = questionID
        _ = clientID
        if let storedRating {
            return storedRating
        }
        storedRating = "满意"
        _ = rating
        return storedRating!
    }

    func fetchSpiritPublicProfile(spiritID: UUID) async throws -> SpiritPublicProfile {
        throw AppError.notFound
    }
}
