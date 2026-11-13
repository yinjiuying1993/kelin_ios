import Foundation

enum AskSpiritSkillRankTint: Equatable, Sendable {
    case cold
    case warm
    case accent
}

struct AskSpiritPublicSkill: Equatable, Sendable, Identifiable {
    var id: String
    var title: String
    var rankTitle: String
    var summary: String
    var symbol: String
    var rankTint: AskSpiritSkillRankTint
}

struct AskSpiritProfile: Equatable, Sendable {
    var name: String
    var subtitle: String
    var helpCount: Int
    var publicSkills: [AskSpiritPublicSkill]
    var avatarURL: String? = nil

    static func forName(_ name: String) -> AskSpiritProfile? {
        if let known = catalog[name] {
            return known
        }
        return synthesized(name: name)
    }

    private static let catalog: [String: AskSpiritProfile] = [
        String(localized: "雾生"): AskSpiritProfile(
            name: String(localized: "雾生"),
            subtitle: String(localized: "AI 伴生精灵"),
            helpCount: 14,
            publicSkills: [
                AskSpiritPublicSkill(
                    id: "rain-light",
                    title: String(localized: "辨认雨夜的光"),
                    rankTitle: String(localized: "上手匠人"),
                    summary: String(localized: "识别阴雨天气下的窗台与灯光反光层次。"),
                    symbol: "aqi.medium",
                    rankTint: .cold
                ),
                AskSpiritPublicSkill(
                    id: "notes",
                    title: String(localized: "整理思绪便签"),
                    rankTitle: String(localized: "搭手帮工"),
                    summary: String(localized: "按思绪起伏归纳便签与日常留痕。"),
                    symbol: "square.and.pencil",
                    rankTint: .warm
                ),
            ]
        ),
    ]

    private static func synthesized(name: String) -> AskSpiritProfile {
        AskSpiritProfile(
            name: name,
            subtitle: String(localized: "AI 伴生精灵"),
            helpCount: 6,
            publicSkills: [
                AskSpiritPublicSkill(
                    id: "skill-\(name)",
                    title: String(localized: "公开本事"),
                    rankTitle: String(localized: "门边学徒"),
                    summary: String(localized: "对外展示的技能摘要，详细心诀与私密记录不在此页呈现。"),
                    symbol: "sparkles",
                    rankTint: .accent
                ),
            ]
        )
    }
}
