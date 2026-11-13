import XCTest
@testable import Kelin

final class V3T11Tests: XCTestCase {
    private let decoder = APIDecoding.makeJSONDecoder()

    func testSubmitQuestionResponseMapsMatchedRecord() throws {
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
        let dto = try decoder.decode(AskSubmitQuestionResultDTO.self, from: Data(json.utf8))
        let result = AskMapper.mapSubmitResult(dto)
        XCTAssertTrue(result.matched)
        let content = AskMapper.mapAnswerContent(try XCTUnwrap(result.question))
        XCTAssertEqual(content.question, "茶叶用多少度的水")
        XCTAssertEqual(content.answererName, "雾生")
        XCTAssertEqual(content.answerParagraphs, ["先烧开，再放凉到大约八十度。"])
        XCTAssertEqual(content.reviewRecordID, "00000000-0000-4000-8000-0000000000a1")
    }

    func testUnmatchedSubmitMapsToNilQuestion() throws {
        let json = """
        { "matched": false, "question": null }
        """
        let dto = try decoder.decode(AskSubmitQuestionResultDTO.self, from: Data(json.utf8))
        let result = AskMapper.mapSubmitResult(dto)
        XCTAssertFalse(result.matched)
        XCTAssertNil(result.question)
    }

    func testQuestionTextLengthValidation() {
        XCTAssertThrowsError(try AskQuestionRules.normalizedQuestionText(" "))
        let text = String(repeating: "问", count: 500)
        XCTAssertEqual(try AskQuestionRules.normalizedQuestionText(text), text)
    }

    @MainActor
    func testMatchingViewModelSetsUnmatchedOutcome() async {
        let service = UnmatchedAskService()
        let model = AskMatchingViewModel(
            questionText: "接不住这个问题",
            askService: service,
            clientIDs: V3ClientIDStore(localStore: LocalStore(modelContainer: try! KelinModelContainerFactory.makeInMemoryContainer())),
            accountUserID: { UUID() },
            usesRemoteAPI: true,
            isOffline: false
        )
        await model.runMatch()
        XCTAssertEqual(model.outcome, .unmatched(question: "接不住这个问题"))
    }
}

private actor UnmatchedAskService: AskServiceProtocol {
    func submitQuestion(clientID: UUID, text: String) async throws -> AskSubmitQuestionResult {
        _ = clientID
        _ = text
        return AskSubmitQuestionResult(matched: false, question: nil)
    }

    func fetchRecentQuestions() async throws -> [AskQuestionRecord] {
        throw AppError.notFound
    }

    func listQuestions(view: String, cursor: String?) async throws -> AskQuestionListPage {
        _ = view
        _ = cursor
        throw AppError.notFound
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
