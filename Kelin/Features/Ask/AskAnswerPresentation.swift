import Foundation

struct AskAnswerContent: Equatable, Hashable, Sendable {
    var questionID: UUID
    var question: String
    var answererName: String
    var skillTitle: String
    var rankTitle: String
    var sceneBadge: String
    var answerParagraphs: [String]
    var closingNote: String
    var skillFooter: String
    var timeFooter: String
    var reviewRecordID: String
    var turns: [AskTurn]
    var isReviewPending: Bool
    var official = false

    static func sample(question: String) -> AskAnswerContent {
        AskAnswerContent(
            questionID: UUID(uuidString: "00000000-0000-4000-8000-000000000001")!,
            question: question,
            answererName: "雾生",
            skillTitle: "辨认雨夜的光",
            rankTitle: "上手匠人",
            sceneBadge: "夜半 · 心境求问",
            answerParagraphs: [
                "雨夜里的积水像一面被打碎的铜镜。路灯晕开的时候，先别看水面正中央最亮的光团，看光晕外缘那一圈细碎跳动的波纹环。",
                "当雨势极密时，光圈周围会有无数密集的银白色微溅针尖，光斑边缘是毛糙发散的；若是细雨，光斑外缘依然能看清地面柏油的暗灰纹理，水纹只在边缘缓缓推移。",
            ],
            closingNote: "记住，光晕不看亮处，看暗与明交界的那道虚边。我是根据主人教会的见闻来与你印证的。",
            skillFooter: "技能 · 《辨认雨夜的光》",
            timeFooter: "夜半 · 记",
            reviewRecordID: "rain",
            turns: [],
            isReviewPending: true
        )
    }
}
