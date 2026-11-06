import XCTest
@testable import Kelin

final class V3T08Tests: XCTestCase {
    private let decoder = APIDecoding.makeJSONDecoder()

    func testRedeemStatusResponseMapsFields() throws {
        let json = """
        {
          "eligible": true,
          "total_points": 1200,
          "redeemed": false
        }
        """
        let dto = try decoder.decode(CraftRedeemStatusDTO.self, from: Data(json.utf8))
        let status = CraftMapper.mapRedeemStatus(dto)
        XCTAssertTrue(status.eligible)
        XCTAssertEqual(status.totalPoints, 1200)
        XCTAssertFalse(status.redeemed)
        XCTAssertEqual(status.treasury.redeemGap, 0)
    }

    func testRedeemEndpointIsGETWithoutBody() {
        let endpoint = APIEndpoint.craftRedeemStatus()
        XCTAssertEqual(endpoint.method, .get)
        XCTAssertNil(endpoint.body)
    }

    @MainActor
    func testRemoteLoadUsesServiceEligibleFlag() async {
        let service = RedeemTrackingService()
        let model = CraftRedeemViewModel(
            craftService: service,
            usesRemoteAPI: true,
            isOffline: false,
            fallbackTreasury: CraftPresentationRules.treasury(totalPoints: 0)
        )
        await model.load()
        XCTAssertTrue(model.isEligibleForContact)
        XCTAssertEqual(model.treasury.points, 1050)
        XCTAssertFalse(model.hasCompletedRedeem)
    }

    @MainActor
    func testRedeemedDisablesContactEvenWhenPointsHigh() async {
        let service = RedeemAlreadyRedeemedService()
        let model = CraftRedeemViewModel(
            craftService: service,
            usesRemoteAPI: true,
            isOffline: false,
            fallbackTreasury: CraftPresentationRules.treasury(totalPoints: 0)
        )
        await model.load()
        XCTAssertFalse(model.isEligibleForContact)
        XCTAssertTrue(model.hasCompletedRedeem)
        XCTAssertEqual(model.treasury.points, 1500)
    }
}

private actor RedeemTrackingService: CraftServiceProtocol {
    func fetchRedeemStatus() async throws -> CraftRedeemStatus {
        CraftRedeemStatus(eligible: true, totalPoints: 1050, redeemed: false)
    }

    func listSkills(cursor: String?) async throws -> CraftSkillPage { throw AppError.notFound }
    func createSkill(
        clientID: UUID,
        title: String,
        keywords: [String],
        description: String,
        referenceLinks: [String]
    ) async throws -> CraftSkillDetailContent { throw AppError.notFound }
    func startSelfTest(craftID: UUID) async throws -> CraftSelfTestSession { throw AppError.notFound }
    func sendSelfTestTurn(ticket: UUID, text: String) async throws -> String { throw AppError.notFound }
    func fetchSkill(craftID: UUID) async throws -> CraftSkillDetailContent { throw AppError.notFound }
    func updateSkill(
        craftID: UUID,
        clientID: UUID,
        title: String,
        keywords: [String],
        description: String,
        referenceLinks: [String]
    ) async throws -> CraftSkillDetailContent { throw AppError.notFound }
    func setSkillVisibility(
        craftID: UUID,
        clientID: UUID,
        isPublic: Bool
    ) async throws -> CraftSkillDetailContent { throw AppError.notFound }
    func deleteSkill(craftID: UUID, clientID: UUID) async throws {}
}

private actor RedeemAlreadyRedeemedService: CraftServiceProtocol {
    func fetchRedeemStatus() async throws -> CraftRedeemStatus {
        CraftRedeemStatus(eligible: false, totalPoints: 1500, redeemed: true)
    }

    func listSkills(cursor: String?) async throws -> CraftSkillPage { throw AppError.notFound }
    func createSkill(
        clientID: UUID,
        title: String,
        keywords: [String],
        description: String,
        referenceLinks: [String]
    ) async throws -> CraftSkillDetailContent { throw AppError.notFound }
    func startSelfTest(craftID: UUID) async throws -> CraftSelfTestSession { throw AppError.notFound }
    func sendSelfTestTurn(ticket: UUID, text: String) async throws -> String { throw AppError.notFound }
    func fetchSkill(craftID: UUID) async throws -> CraftSkillDetailContent { throw AppError.notFound }
    func updateSkill(
        craftID: UUID,
        clientID: UUID,
        title: String,
        keywords: [String],
        description: String,
        referenceLinks: [String]
    ) async throws -> CraftSkillDetailContent { throw AppError.notFound }
    func setSkillVisibility(
        craftID: UUID,
        clientID: UUID,
        isPublic: Bool
    ) async throws -> CraftSkillDetailContent { throw AppError.notFound }
    func deleteSkill(craftID: UUID, clientID: UUID) async throws {}
}
