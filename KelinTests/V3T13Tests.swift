import XCTest
@testable import Kelin

final class V3T13Tests: XCTestCase {
    private let decoder = APIDecoding.makeJSONDecoder()
    private let questionID = UUID(uuidString: "00000000-0000-4000-8000-0000000000b1")!

    func testDetailResponseMapsTurns() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000b1",
          "question": "追问测试",
          "spirit_name": "雾生",
          "official": false,
          "rank_name": "门边学徒",
          "rated": false,
          "rating": null,
          "turns": [
            { "role": "user", "text": "追问测试" },
            { "role": "spirit", "text": "首答" },
            { "role": "user", "text": "再问一下" },
            { "role": "spirit", "text": "续答" }
          ]
        }
        """
        let dto = try decoder.decode(AskQuestionRecordDTO.self, from: Data(json.utf8))
        let record = AskMapper.mapQuestionRecord(dto)
        let detail = AskMapper.mapDetailContent(record)
        XCTAssertEqual(detail.turns.count, 4)
        XCTAssertTrue(detail.isReviewPending)
    }

    @MainActor
    func testAnswerViewModelAppendsFollowUpTurns() async {
        let service = FollowUpAskService()
        let model = AskAnswerViewModel(
            initialContent: AskMapper.mapAnswerContent(sampleRecord(rated: false)),
            askService: service,
            clientIDs: V3ClientIDStore(localStore: LocalStore(modelContainer: try! KelinModelContainerFactory.makeInMemoryContainer())),
            accountUserID: { UUID() },
            usesRemoteAPI: true,
            isOffline: false
        )
        await model.sendFollowUp("第二问")
        XCTAssertEqual(model.turns.count, 4)
        XCTAssertEqual(model.turns.last?.role, "spirit")
        XCTAssertEqual(model.turns.last?.text, "续答文案")
    }

    @MainActor
    func testAskClosedDisablesFollowUp() async {
        let service = FollowUpAskService(closedOn: "已评价")
        let model = AskAnswerViewModel(
            initialContent: AskMapper.mapAnswerContent(sampleRecord(rated: false)),
            askService: service,
            clientIDs: V3ClientIDStore(localStore: LocalStore(modelContainer: try! KelinModelContainerFactory.makeInMemoryContainer())),
            accountUserID: { UUID() },
            usesRemoteAPI: true,
            isOffline: false
        )
        await model.sendFollowUp("已评价后追问")
        XCTAssertFalse(model.isReviewPending)
        XCTAssertFalse(model.canSendFollowUp)
        XCTAssertEqual(model.followUpError, .askClosed)
    }

    @MainActor
    func testDetailViewModelLoadsRemoteRecord() async {
        let service = FollowUpAskService()
        let model = AskQuestionDetailViewModel(
            questionID: questionID.uuidString,
            askService: service,
            usesRemoteAPI: true,
            isOffline: false
        )
        await model.load()
        XCTAssertNotNil(model.content)
        XCTAssertEqual(model.content?.turns.count, 2)
    }

    private func sampleRecord(rated: Bool) -> AskQuestionRecord {
        AskQuestionRecord(
            id: questionID,
            question: "首问",
            spiritName: "雾生",
            spiritID: UUID(uuidString: "00000000-0000-4000-8000-0000000000a8"),
            rankName: "门边学徒",
            rated: rated,
            rating: rated ? "满意" : nil,
            turns: [
                AskTurn(role: "user", text: "首问"),
                AskTurn(role: "spirit", text: "首答"),
            ]
        )
    }
}

private actor FollowUpAskService: AskServiceProtocol {
    private let closedOn: String?

    init(closedOn: String? = nil) {
        self.closedOn = closedOn
    }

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
            question: "首问",
            spiritName: "雾生",
            spiritID: UUID(uuidString: "00000000-0000-4000-8000-0000000000a8"),
            rankName: "门边学徒",
            rated: false,
            rating: nil,
            turns: [
                AskTurn(role: "user", text: "首问"),
                AskTurn(role: "spirit", text: "首答"),
            ]
        )
    }

    func sendFollowUpTurn(questionID: UUID, clientID: UUID, text: String) async throws -> String {
        _ = questionID
        _ = clientID
        if let closedOn, text.contains(closedOn) {
            throw AppError.askClosed
        }
        return "续答文案"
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
