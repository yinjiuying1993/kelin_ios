import XCTest
@testable import Kelin

final class V3T07Tests: XCTestCase {
    func testNormalizedTurnTextRequiresOneToFiveHundredCharacters() throws {
        XCTAssertThrowsError(try CraftSelfTestRules.normalizedTurnText("   ")) { error in
            XCTAssertEqual(error as? AppError, .invalidInput(craftFieldKey: nil))
        }
        let fiveHundred = String(repeating: "字", count: 500)
        XCTAssertEqual(try CraftSelfTestRules.normalizedTurnText("  \(fiveHundred)  "), fiveHundred)
        let tooLong = String(repeating: "a", count: 501)
        XCTAssertThrowsError(try CraftSelfTestRules.normalizedTurnText(tooLong))
    }

    func testTurnRequestEncodesTicketAndTextOnly() throws {
        let ticket = UUID(uuidString: "00000000-0000-4000-8000-000000000003")!
        let body = try APIDecoding.encodeBody(CraftSelfTestTurnRequestDTO(ticket: ticket, text: "你好"))
        let json = try XCTUnwrap(String(data: body, encoding: .utf8))
        XCTAssertTrue(json.contains("ticket"))
        XCTAssertTrue(json.contains("text"))
        XCTAssertFalse(json.contains("history"))
    }

    @MainActor
    func testBootstrapWithoutCraftIDBlocksRemoteSelfTest() async {
        let context = CraftSelfTestContext(
            craftID: nil,
            skillTitle: "草稿",
            keywords: [],
            teachingNotes: "",
            isPublic: true,
            spiritName: "雾生",
            usesRemoteSelfTest: true,
            includesSampleThread: false
        )
        let model = CraftSelfTestViewModel(
            context: context,
            craftService: SelfTestTrackingService(),
            isOffline: false
        )
        await model.bootstrapIfNeeded()
        XCTAssertTrue(model.inputDisabled)
        XCTAssertNotNil(model.statusMessage)
    }

    @MainActor
    func testRemoteSendTurnCallsServiceWithTicket() async {
        let craftID = UUID(uuidString: "00000000-0000-4000-8000-0000000000c1")!
        let context = CraftSelfTestContext(
            craftID: craftID,
            skillTitle: "泡茶",
            keywords: ["水温"],
            teachingNotes: "先烧水",
            isPublic: true,
            spiritName: "雾生",
            usesRemoteSelfTest: true,
            includesSampleThread: false
        )
        let service = SelfTestTrackingService()
        let model = CraftSelfTestViewModel(context: context, craftService: service, isOffline: false)
        await model.bootstrapIfNeeded()
        await model.sendTurn("今天水温多少合适？")
        let turnCalls = await service.turnCalls
        XCTAssertEqual(turnCalls, 1)
        if case let .spiritReply(_, body) = model.messages.last {
            XCTAssertEqual(body, "mock-reply")
        } else {
            XCTFail("expected spirit reply message")
        }
    }
}

private actor SelfTestTrackingService: CraftServiceProtocol {
    private(set) var turnCalls = 0
    private var sessionTicket = UUID(uuidString: "00000000-0000-4000-8000-000000000099")!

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
        throw AppError.notFound
    }

    func startSelfTest(craftID: UUID) async throws -> CraftSelfTestSession {
        _ = craftID
        return CraftSelfTestSession(ticket: sessionTicket, expiresAt: Date().addingTimeInterval(1800))
    }

    func sendSelfTestTurn(ticket: UUID, text: String) async throws -> String {
        _ = ticket
        _ = text
        turnCalls += 1
        return "mock-reply"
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

    func deleteSkill(craftID: UUID, clientID: UUID) async throws {}
    func fetchRedeemStatus() async throws -> CraftRedeemStatus { throw AppError.notFound }
}
