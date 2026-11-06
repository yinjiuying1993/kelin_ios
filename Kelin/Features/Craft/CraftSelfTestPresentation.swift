import Foundation

struct CraftSelfTestContext: Hashable, Sendable {
    var craftID: UUID?
    var skillTitle: String
    var keywords: [String]
    var teachingNotes: String
    var isPublic: Bool
    var spiritName: String
    var usesRemoteSelfTest: Bool
    var includesSampleThread: Bool

    var keywordCount: Int { keywords.count }

    var descriptionCharCount: Int {
        teachingNotes.trimmingCharacters(in: .whitespacesAndNewlines).count
    }

    var visibilityLabel: String {
        isPublic ? String(localized: "默认公开") : String(localized: "暂留私密")
    }

    var quickPrompts: [String] {
        if !keywords.isEmpty {
            return Array(keywords.prefix(3))
        }
        return [
            String(localized: "试着问一句相关的问题"),
            String(localized: "边界情况怎么接"),
        ]
    }

    static func from(detail: CraftSkillDetailContent, usesRemoteSelfTest: Bool) -> CraftSelfTestContext {
        CraftSelfTestContext(
            craftID: CraftPresentationRules.parseCraftID(detail.skill.id),
            skillTitle: detail.skill.title,
            keywords: detail.keywords,
            teachingNotes: detail.teachingNotes,
            isPublic: detail.skill.isPublic,
            spiritName: String(localized: "雾生"),
            usesRemoteSelfTest: usesRemoteSelfTest,
            includesSampleThread: !usesRemoteSelfTest && detail.skill.id == "rain-light"
        )
    }

    static func from(draft: TeachSkillDraft, usesRemoteSelfTest: Bool) -> CraftSelfTestContext {
        let keywordLines = draft.keywords
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        return CraftSelfTestContext(
            craftID: nil,
            skillTitle: draft.title.isEmpty ? String(localized: "未命名本事") : draft.title,
            keywords: keywordLines,
            teachingNotes: draft.detail,
            isPublic: true,
            spiritName: String(localized: "雾生"),
            usesRemoteSelfTest: usesRemoteSelfTest,
            includesSampleThread: false
        )
    }

    func initialMessages() -> [CraftSelfTestMessage] {
        var items: [CraftSelfTestMessage] = [
            .greeting(spiritName: spiritName, quickPrompts: quickPrompts),
        ]
        if includesSampleThread {
            items.append(contentsOf: Self.rainLightSampleThread(skillTitle: skillTitle, spiritName: spiritName))
        }
        return items
    }

    private static func rainLightSampleThread(skillTitle: String, spiritName: String) -> [CraftSelfTestMessage] {
        [
            .userPrompt(
                label: String(localized: "你 (模拟提问)"),
                text: String(localized: "下雨天路灯坏了，窗台很暗，怎样借着远处微光看清反光？"),
                hitSummary: String(localized: "命中: 窗外很暗的时候 / 下雨天路灯坏了")
            ),
            .spiritMatched(
                spiritName: spiritName,
                skillTitle: skillTitle,
                matchTitle: String(localized: "命中本事: \(skillTitle) · 匹配置信度 96%"),
                body: String(
                    localized:
                        "在阴雨天且天色转暗时，先观察窗台与地面的微弱反光。如果路灯昏黄或损坏，可以借助远处建筑散射的泛光；关键是辨识雨丝划过窗面时的断续反光线，观察反光带与周围冷暖色温差，只要能描述出明暗冷暖交界即算判断准确。"
                ),
                footnote: String(
                    localized:
                        "依据当前「详细描述」生成。此回复完整涵盖了阴雨夜色、散射光源和冷暖反光差判断，符合你设定的标准。"
                ),
                showFeedback: true
            ),
            .userPrompt(
                label: String(localized: "你 (边缘测试)"),
                text: String(localized: "那如果周围完全没有路灯和建筑光呢？"),
                hitSummary: nil,
                edgeTag: String(localized: "触发弱相关边界")
            ),
            .spiritFallback(
                spiritName: spiritName,
                body: String(
                    localized:
                        "如果完全没有人工光源，这门本事目前设定的规则主要依据路灯与环境反光，可能会提示接不住或需观察天光边缘。"
                ),
                tip: String(
                    localized:
                        "如果你希望它能应对全黑情况，建议在详细描述里补充「无光源时的辨光方法」或添加关键词「完全无灯」。"
                )
            ),
        ]
    }
}

enum CraftSelfTestMessage: Identifiable, Equatable, Sendable {
    case greeting(spiritName: String, quickPrompts: [String])
    case userPrompt(label: String, text: String, hitSummary: String?, edgeTag: String? = nil)
    case spiritMatched(
        spiritName: String,
        skillTitle: String,
        matchTitle: String,
        body: String,
        footnote: String,
        showFeedback: Bool
    )
    case spiritFallback(spiritName: String, body: String, tip: String)
    case spiritReply(spiritName: String, body: String)
    case userLive(id: UUID, text: String)

    var id: String {
        switch self {
        case let .greeting(name, prompts):
            "greeting-\(name)-\(prompts.count)"
        case let .userPrompt(label, text, hit, edge):
            "user-\(label)-\(text)-\(hit ?? "")-\(edge ?? "")"
        case let .spiritMatched(name, skill, match, body, _, showFeedback):
            "spirit-\(name)-\(skill)-\(match)-\(body.prefix(20))-\(showFeedback)"
        case let .spiritFallback(name, body, tip):
            "fallback-\(name)-\(body.prefix(12))-\(tip.prefix(12))"
        case let .spiritReply(name, body):
            "reply-\(name)-\(body.prefix(24))"
        case let .userLive(id, _):
            id.uuidString
        }
    }
}
