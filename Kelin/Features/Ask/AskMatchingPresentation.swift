import Foundation

struct AskMatchingContext: Equatable, Sendable {
    var question: String
    var skillTitle: String

    static func pending(question: String) -> AskMatchingContext {
        AskMatchingContext(question: question, skillTitle: "")
    }

    static func sample(question: String) -> AskMatchingContext {
        AskMatchingContext(
            question: question,
            skillTitle: "辨认雨夜的光"
        )
    }

    var fluxLines: [String] {
        if skillTitle.isEmpty {
            return [
                String(localized: "正在感知与你问题相近的本事…"),
                String(localized: "正在拂照水影之下的光晕层次…"),
                String(localized: "正向潜心研艺之境投递契约…"),
                String(localized: "感知雨势渐起，寻访擅观夜景的灵伴…"),
            ]
        }
        return [
            String(localized: "正在感知技能《\(skillTitle)》…"),
            String(localized: "正在拂照水影之下的光晕层次…"),
            String(localized: "正向潜心研艺之境投递契约…"),
            String(localized: "感知雨势渐起，寻访擅观夜景的灵伴…"),
        ]
    }
}
