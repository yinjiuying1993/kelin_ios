import Foundation

enum CraftMapper {
    static func mapPage(_ dto: CraftSkillListPageDTO, now: Date = Date()) -> CraftSkillPage {
        CraftSkillPage(
            totalPoints: dto.totalPoints,
            skills: dto.items.map { mapListItem($0, now: now) },
            nextCursor: dto.nextCursor,
            hasMore: dto.hasMore
        )
    }

    static func mapListItem(_ dto: CraftSkillListItemDTO, now: Date = Date()) -> CraftSkill {
        CraftSkill(
            id: dto.id.uuidString.lowercased(),
            title: dto.title,
            isPublic: dto.visibility == "public",
            rankTitle: dto.rankName ?? String(localized: "门边学徒"),
            points: dto.points,
            lastTaught: CraftPresentationRules.lastTaughtLabel(updatedAt: dto.updatedAt, now: now),
            pointsToNextRank: dto.pointsToNext
        )
    }

    static func mapDetail(_ dto: CraftSkillDetailDTO, now: Date = Date()) -> CraftSkillDetailContent {
        let skill = CraftSkill(
            id: dto.id.uuidString.lowercased(),
            title: dto.title,
            isPublic: dto.visibility == "public",
            rankTitle: dto.rankName ?? String(localized: "门边学徒"),
            points: dto.points,
            lastTaught: CraftPresentationRules.lastTaughtLabel(updatedAt: dto.updatedAt, now: now),
            pointsToNextRank: dto.pointsToNext
        )
        let primaryLink = dto.referenceLinks.first
        let linkHost = primaryLink.flatMap { URL(string: $0)?.host }
        return CraftSkillDetailContent(
            skill: skill,
            skillCode: String(dto.id.uuidString.lowercased().prefix(8)),
            resonanceQuote: String(localized: "这门本事已写入，可在问艺里被找到。"),
            nextRankTitle: dto.atMaxRank
                ? (dto.rankName ?? String(localized: "已满阶"))
                : String(localized: "下一阶"),
            previousRankLabel: dto.rankName ?? String(localized: "门边学徒"),
            keywords: dto.keywords,
            teachingNotes: dto.description,
            referenceURL: primaryLink,
            referencePath: linkHost,
            referenceSubtitle: primaryLink == nil ? nil : String(localized: "参考链接")
        )
    }

    static func mapRedeemStatus(_ dto: CraftRedeemStatusDTO) -> CraftRedeemStatus {
        CraftRedeemStatus(
            eligible: dto.eligible,
            totalPoints: dto.totalPoints,
            redeemed: dto.redeemed
        )
    }
}
