import Foundation

actor MockCraftService: CraftServiceProtocol {
    func listSkills(cursor: String?) async throws -> CraftSkillPage {
        _ = cursor
        let sample = CraftBoard.sample
        return CraftSkillPage(
            totalPoints: sample.treasury.points,
            skills: sample.skills,
            nextCursor: nil,
            hasMore: false
        )
    }

    func createSkill(
        clientID: UUID,
        title: String,
        keywords: [String],
        description: String,
        referenceLinks: [String]
    ) async throws -> CraftSkillDetailContent {
        _ = clientID
        let skill = CraftSkill(
            id: UUID().uuidString.lowercased(),
            title: title,
            isPublic: true,
            rankTitle: String(localized: "门边学徒"),
            points: 0,
            lastTaught: String(localized: "刚刚"),
            pointsToNextRank: 100
        )
        return CraftSkillDetailContent(
            skill: skill,
            skillCode: String(skill.id.prefix(8)),
            resonanceQuote: String(localized: "这门本事已写入，可在问艺里被找到。"),
            nextRankTitle: String(localized: "搭手帮工"),
            previousRankLabel: String(localized: "门边学徒"),
            keywords: keywords,
            teachingNotes: description,
            referenceURL: referenceLinks.first,
            referencePath: referenceLinks.first.flatMap { URL(string: $0)?.host },
            referenceSubtitle: referenceLinks.isEmpty ? nil : String(localized: "参考链接")
        )
    }

    func fetchSkill(craftID: UUID) async throws -> CraftSkillDetailContent {
        let id = craftID.uuidString.lowercased()
        if let detail = CraftBoard.sample.skillDetail(id: id) {
            return detail
        }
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
        _ = clientID
        var base = try await fetchSkill(craftID: craftID)
        let skill = CraftSkill(
            id: base.skill.id,
            title: title,
            isPublic: base.skill.isPublic,
            rankTitle: base.skill.rankTitle,
            points: base.skill.points,
            lastTaught: base.skill.lastTaught,
            pointsToNextRank: base.skill.pointsToNextRank
        )
        return CraftSkillDetailContent(
            skill: skill,
            skillCode: base.skillCode,
            resonanceQuote: base.resonanceQuote,
            nextRankTitle: base.nextRankTitle,
            previousRankLabel: base.previousRankLabel,
            keywords: keywords,
            teachingNotes: description,
            referenceURL: referenceLinks.first,
            referencePath: referenceLinks.first.flatMap { URL(string: $0)?.host },
            referenceSubtitle: referenceLinks.isEmpty ? nil : base.referenceSubtitle
        )
    }

    func setSkillVisibility(
        craftID: UUID,
        clientID: UUID,
        isPublic: Bool
    ) async throws -> CraftSkillDetailContent {
        _ = clientID
        let base = try await fetchSkill(craftID: craftID)
        let skill = CraftSkill(
            id: base.skill.id,
            title: base.skill.title,
            isPublic: isPublic,
            rankTitle: base.skill.rankTitle,
            points: base.skill.points,
            lastTaught: base.skill.lastTaught,
            pointsToNextRank: base.skill.pointsToNextRank
        )
        return CraftSkillDetailContent(
            skill: skill,
            skillCode: base.skillCode,
            resonanceQuote: base.resonanceQuote,
            nextRankTitle: base.nextRankTitle,
            previousRankLabel: base.previousRankLabel,
            keywords: base.keywords,
            teachingNotes: base.teachingNotes,
            referenceURL: base.referenceURL,
            referencePath: base.referencePath,
            referenceSubtitle: base.referenceSubtitle
        )
    }

    func deleteSkill(craftID: UUID, clientID: UUID) async throws {
        _ = clientID
        _ = craftID
    }

    func startSelfTest(craftID: UUID) async throws -> CraftSelfTestSession {
        _ = craftID
        return CraftSelfTestSession(
            ticket: UUID(),
            expiresAt: Date().addingTimeInterval(30 * 60)
        )
    }

    func sendSelfTestTurn(ticket: UUID, text: String) async throws -> String {
        _ = ticket
        _ = text
        return String(localized: "自测回复")
    }

    func fetchRedeemStatus() async throws -> CraftRedeemStatus {
        let points = CraftBoard.sample.treasury.points
        return CraftRedeemStatus(
            eligible: points >= CraftPresentationRules.redeemThresholdPoints,
            totalPoints: points,
            redeemed: false
        )
    }
}
