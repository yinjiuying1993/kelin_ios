import Foundation

enum AskReview: Equatable, Sendable {
    case pending
    case pleased(String)
}

enum AskAnswererTone: Equatable, Sendable {
    case accent
    case warm
    case cold
}

struct AskRecord: Equatable, Sendable, Identifiable {
    var id: String
    var spiritID: String? = nil
    var official = false
    var answerer: String
    var tone: AskAnswererTone
    var rankTitle: String
    var askedAt: String
    var question: String
    var skillTitle: String
    var review: AskReview
}

struct AskBoard: Equatable, Sendable {
    var recent: [AskRecord]
    var helpCount: Int

    static let sample = AskBoard(
        recent: [
            AskRecord(
                id: "rain",
                spiritID: "00000000-0000-4000-8000-0000000000a8",
                answerer: "雾生 为你解答",
                tone: .accent,
                rankTitle: "上手匠人",
                askedAt: "今天 14:20",
                question: "阴雨天的窗台光线暗，怎样借着路灯记录反光？",
                skillTitle: "辨认雨夜的光",
                review: .pending
            ),
            AskRecord(
                id: "tea",
                spiritID: "00000000-0000-4000-8000-0000000000a9",
                answerer: "夜山 为你解答",
                tone: .warm,
                rankTitle: "门边学徒",
                askedAt: "昨天 20:15",
                question: "手冲茶第一道出汤时间掌握不好，如何拿捏茶气？",
                skillTitle: "茶室品茗冲泡手记",
                review: .pleased("非常满意")
            ),
            AskRecord(
                id: "notes",
                spiritID: "00000000-0000-4000-8000-0000000000ac",
                answerer: "素纸 为你解答",
                tone: .cold,
                rankTitle: "搭手帮工",
                askedAt: "3天前",
                question: "随手记下的事情容易乱，怎么按心情快速归档？",
                skillTitle: "整理思绪便签",
                review: .pending
            ),
        ],
        helpCount: 42
    )
}
