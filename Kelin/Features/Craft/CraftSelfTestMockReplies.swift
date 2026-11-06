import Foundation

enum CraftSelfTestMockReplies {
    static func reply(for context: CraftSelfTestContext, userText: String) -> CraftSelfTestMessage {
        let trimmed = userText.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        let weak = lower.contains(String(localized: "完全没有")) || lower.contains(String(localized: "无灯"))
            || lower.contains(String(localized: "没有光"))
        if weak {
            return .spiritFallback(
                spiritName: context.spiritName,
                body: String(
                    localized:
                        "如果完全没有人工光源，这门本事目前设定的规则主要依据路灯与环境反光，可能会提示接不住或需观察天光边缘。"
                ),
                tip: String(
                    localized:
                        "如果你希望它能应对全黑情况，建议在详细描述里补充「无光源时的辨光方法」或添加关键词「完全无灯」。"
                )
            )
        }

        let hits = context.keywords.filter { trimmed.contains($0) }
        if hits.isEmpty {
            return .spiritMatched(
                spiritName: context.spiritName,
                skillTitle: context.skillTitle,
                matchTitle: String(localized: "命中本事: \(context.skillTitle) · 匹配置信度 72%"),
                body: context.teachingNotes.isEmpty ? String(localized: "自测回复") : context.teachingNotes,
                footnote: String(localized: "依据当前「详细描述」生成。可继续微调关键词与描述。"),
                showFeedback: false
            )
        }

        let body = context.teachingNotes.isEmpty
            ? String(localized: "自测回复")
            : String(
                localized:
                    "在阴雨天且天色转暗时，先观察窗台与地面的微弱反光。如果路灯昏黄或损坏，可以借助远处建筑散射的泛光；关键是辨识雨丝划过窗面时的断续反光线，观察反光带与周围冷暖色温差，只要能描述出明暗冷暖交界即算判断准确。"
            )
        return .spiritMatched(
            spiritName: context.spiritName,
            skillTitle: context.skillTitle,
            matchTitle: String(localized: "命中本事: \(context.skillTitle) · 匹配置信度 96%"),
            body: body,
            footnote: String(
                localized:
                    "依据当前「详细描述」生成。此回复完整涵盖了阴雨夜色、散射光源和冷暖反光差判断，符合你设定的标准。"
            ),
            showFeedback: false
        )
    }
}
