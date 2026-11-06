import Foundation

struct CraftSkillPage: Equatable, Sendable {
    let totalPoints: Int
    let skills: [CraftSkill]
    let nextCursor: String?
    let hasMore: Bool

    var board: CraftBoard {
        CraftBoard(
            treasury: CraftPresentationRules.treasury(totalPoints: totalPoints),
            skills: skills
        )
    }
}

struct CraftRedeemStatus: Equatable, Sendable {
    let eligible: Bool
    let totalPoints: Int
    let redeemed: Bool

    var treasury: CraftTreasury {
        CraftPresentationRules.treasury(totalPoints: totalPoints)
    }
}

protocol CraftServiceProtocol: Sendable {
    func listSkills(cursor: String?) async throws -> CraftSkillPage
    func createSkill(
        clientID: UUID,
        title: String,
        keywords: [String],
        description: String,
        referenceLinks: [String]
    ) async throws -> CraftSkillDetailContent
    func startSelfTest(craftID: UUID) async throws -> CraftSelfTestSession
    func sendSelfTestTurn(ticket: UUID, text: String) async throws -> String
    func fetchSkill(craftID: UUID) async throws -> CraftSkillDetailContent
    func updateSkill(
        craftID: UUID,
        clientID: UUID,
        title: String,
        keywords: [String],
        description: String,
        referenceLinks: [String]
    ) async throws -> CraftSkillDetailContent
    func setSkillVisibility(
        craftID: UUID,
        clientID: UUID,
        isPublic: Bool
    ) async throws -> CraftSkillDetailContent
    func deleteSkill(craftID: UUID, clientID: UUID) async throws
    func fetchRedeemStatus() async throws -> CraftRedeemStatus
}
