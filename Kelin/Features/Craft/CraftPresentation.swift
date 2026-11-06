import Foundation

struct CraftTreasury: Equatable, Sendable {
    var points: Int
    var redeemThreshold: Int
    var redeemGap: Int

    var progress: Double {
        guard redeemThreshold > 0 else { return 0 }
        return min(max(Double(points) / Double(redeemThreshold), 0), 1)
    }
}

struct CraftSkill: Equatable, Sendable, Identifiable {
    var id: String
    var title: String
    var isPublic: Bool
    var rankTitle: String
    var points: Int
    var lastTaught: String
    var pointsToNextRank: Int
}

struct CraftBoard: Equatable, Sendable {
    var treasury: CraftTreasury
    var skills: [CraftSkill]

    static let sample = CraftBoard(
        treasury: CraftTreasury(points: 780, redeemThreshold: 1000, redeemGap: 220),
        skills: [
            CraftSkill(
                id: "rain-light",
                title: "辨认雨夜的光",
                isPublic: true,
                rankTitle: "上手匠人",
                points: 420,
                lastTaught: "昨天 21:40",
                pointsToNextRank: 80
            ),
            CraftSkill(
                id: "notes",
                title: "整理思绪便签",
                isPublic: true,
                rankTitle: "搭手帮工",
                points: 260,
                lastTaught: "3天前",
                pointsToNextRank: 40
            ),
            CraftSkill(
                id: "tea",
                title: "茶室品茗冲泡手记",
                isPublic: false,
                rankTitle: "门边学徒",
                points: 100,
                lastTaught: "上周",
                pointsToNextRank: 50
            ),
        ]
    )

    func skillDetail(id: String) -> CraftSkillDetailContent? {
        guard let skill = skills.first(where: { $0.id == id }) else { return nil }
        return Self.detailContent(for: skill)
    }

    private static func detailContent(for skill: CraftSkill) -> CraftSkillDetailContent {
        switch skill.id {
        case "rain-light":
            CraftSkillDetailContent(
                skill: skill,
                skillCode: "038",
                resonanceQuote: "灵体感知本门技艺的心念感应平稳，已融入日常应答。",
                nextRankTitle: "独当师傅",
                previousRankLabel: "初入此道",
                keywords: ["下雨天路灯坏了", "窗外很暗的时候", "雨夜怎么看光"],
                teachingNotes: """
                在阴雨天且天色转暗时，先观察窗台与地面的微弱反光。如果路灯昏黄，说明雾气较重；做到能够准确描述雨丝反光与周围色温变化即算对。
                """,
                referenceURL: "https://notes.kelin.internal/rain_light_guide",
                referencePath: "notes.kelin.internal/rain_light_guide",
                referenceSubtitle: "内部沉淀文档 · 篇章 12"
            )
        case "notes":
            CraftSkillDetailContent(
                skill: skill,
                skillCode: "021",
                resonanceQuote: "此心法已能应对手头纷杂时的轻量整理。",
                nextRankTitle: "搭手帮工",
                previousRankLabel: "门边学徒",
                keywords: ["事情太多", "便签怎么写", "按心情归档"],
                teachingNotes: "把随手记下的事按轻重与心情分栏，做到三分钟内能找回最近三件待办即算对。",
                referenceURL: nil,
                referencePath: nil,
                referenceSubtitle: nil
            )
        case "tea":
            CraftSkillDetailContent(
                skill: skill,
                skillCode: "007",
                resonanceQuote: "冲泡节奏尚在磨合，适合继续传艺巩固。",
                nextRankTitle: "搭手帮工",
                previousRankLabel: "门边学徒",
                keywords: ["手冲茶", "出汤时间", "茶气"],
                teachingNotes: "第一道注水后三十秒内出汤，观色与香气是否平衡，做到能描述茶气与回甘即算对。",
                referenceURL: nil,
                referencePath: nil,
                referenceSubtitle: nil
            )
        default:
            CraftSkillDetailContent(
                skill: skill,
                skillCode: "---",
                resonanceQuote: "",
                nextRankTitle: String(localized: "下一阶"),
                previousRankLabel: String(localized: "起点"),
                keywords: [],
                teachingNotes: "",
                referenceURL: nil,
                referencePath: nil,
                referenceSubtitle: nil
            )
        }
    }
}

struct CraftSkillDetailContent: Equatable, Sendable {
    var skill: CraftSkill
    var skillCode: String
    var resonanceQuote: String
    var nextRankTitle: String
    var previousRankLabel: String
    var keywords: [String]
    var teachingNotes: String
    var referenceURL: String?
    var referencePath: String?
    var referenceSubtitle: String?

    var nextRankPoints: Int {
        skill.points + skill.pointsToNextRank
    }

    var rankProgress: Double {
        guard nextRankPoints > 0 else { return 0 }
        return min(max(Double(skill.points) / Double(nextRankPoints), 0), 1)
    }
}
