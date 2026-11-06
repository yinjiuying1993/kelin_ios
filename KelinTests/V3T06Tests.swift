import XCTest
@testable import Kelin

final class V3T06Tests: XCTestCase {
    func testParseCraftIDAcceptsLowercaseUUIDString() {
        let raw = "00000000-0000-4000-8000-0000000000c1"
        XCTAssertEqual(CraftPresentationRules.parseCraftID(raw)?.uuidString.lowercased(), raw)
    }

    func testDeleteEndpointIncludesJSONBody() throws {
        let craftID = UUID(uuidString: "00000000-0000-4000-8000-0000000000c1")!
        let clientID = UUID(uuidString: "00000000-0000-4000-8000-000000000002")!
        let body = try APIDecoding.encodeBody(CraftSkillClientIDRequestDTO(clientID: clientID))
        let endpoint = APIEndpoint.craftSkillDelete(craftID: craftID, body: body)
        XCTAssertEqual(endpoint.method, .delete)
        XCTAssertNotNil(endpoint.body)
        XCTAssertTrue(String(data: try XCTUnwrap(endpoint.body), encoding: .utf8)?.contains("client_id") == true)
    }

    @MainActor
    func testDeleteCallsServiceAndOnDeleted() async {
        let service = TrackingCraftService()
        let model = CraftSkillDetailViewModel(
            craftID: UUID(uuidString: "00000000-0000-4000-8000-0000000000c1")!,
            prefetched: CraftBoard.sample.skillDetail(id: "rain-light"),
            craftService: service,
            clientIDs: V3ClientIDStore(localStore: AppEnvironment.preview.makeLocalStore()),
            accountUserID: { UUID() },
            usesRemoteAPI: true,
            isOffline: false
        )
        var deleted = false
        await model.delete { deleted = true }
        XCTAssertTrue(deleted)
        XCTAssertEqual(service.deleteCalls, 1)
    }
}

private actor TrackingCraftService: CraftServiceProtocol {
    private(set) var deleteCalls = 0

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
        deleteCalls += 1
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

    func fetchRedeemStatus() async throws -> CraftRedeemStatus {
        throw AppError.notFound
    }
}
