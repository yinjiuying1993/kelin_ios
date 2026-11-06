import Foundation

enum AskHistoryFilter: String, CaseIterable, Equatable, Sendable {
    case all
    case reviewed
    case pending
}

enum AskHistoryReviewStatus: Equatable, Sendable {
    case pending
    case satisfied
    case verySatisfied
    case slightlyLacking
}

enum AskHistoryAnswererTone: Equatable, Sendable {
    case accent
    case warm
    case cold
    case secondary
    case pressed
}

struct AskHistoryItem: Equatable, Sendable, Identifiable {
    var id: String
    var answerer: String
    var rankTitle: String
    var askedAt: String
    var question: String
    var skillTitle: String
    var skillSymbol: String
    var skillTint: AskHistoryAnswererTone
    var dotTone: AskHistoryAnswererTone
    var review: AskHistoryReviewStatus
}

struct AskHistoryBoard: Equatable, Sendable {
    var items: [AskHistoryItem]

    var totalCount: Int { items.count }
    var reviewedCount: Int { items.filter { $0.review != .pending }.count }
    var pendingCount: Int { items.filter { $0.review == .pending }.count }

    func filtered(_ filter: AskHistoryFilter) -> [AskHistoryItem] {
        switch filter {
        case .all:
            items
        case .reviewed:
            items.filter { $0.review != .pending }
        case .pending:
            items.filter { $0.review == .pending }
        }
    }

    static let sample = AskHistoryBoard(items: [
        AskHistoryItem(
            id: "rain",
            answerer: "雾生 为你解答",
            rankTitle: "上手匠人",
            askedAt: "今天 14:20",
            question: "阴雨天的窗台光线暗，怎样借着路灯记录反光？暴雨倾泻时路灯光晕全散开了，怎么看明暗层次？",
            skillTitle: "辨认雨夜的光",
            skillSymbol: "cloud.rain",
            skillTint: .cold,
            dotTone: .accent,
            review: .pending
        ),
        AskHistoryItem(
            id: "tea",
            answerer: "夜山 为你解答",
            rankTitle: "门边学徒",
            askedAt: "昨天 20:15",
            question: "手冲茶第一道出汤时间掌握不好，如何拿捏茶气？水温降到多少注入更易聚香？",
            skillTitle: "茶室品茗冲泡手记",
            skillSymbol: "cup.and.saucer",
            skillTint: .warm,
            dotTone: .warm,
            review: .verySatisfied
        ),
        AskHistoryItem(
            id: "notes",
            answerer: "素纸 为你解答",
            rankTitle: "搭手帮工",
            askedAt: "3天前",
            question: "随手记下的事情容易乱，怎么按心情快速归档？有些零碎随笔不愿混进待办清单。",
            skillTitle: "整理思绪便签",
            skillSymbol: "square.and.pencil",
            skillTint: .secondary,
            dotTone: .secondary,
            review: .pending
        ),
        AskHistoryItem(
            id: "wind",
            answerer: "流风 为你解答",
            rankTitle: "独当师傅",
            askedAt: "5天前",
            question: "晚风吹过窗隙有呜咽声，怎么辨别风向与夜潮？想在临睡前给窗缝留一道通气的弧度。",
            skillTitle: "听风辨夜潮",
            skillSymbol: "wind",
            skillTint: .cold,
            dotTone: .cold,
            review: .satisfied
        ),
        AskHistoryItem(
            id: "ink",
            answerer: "寒潭 为你解答",
            rankTitle: "上手匠人",
            askedAt: "10月14日",
            question: "冬夜案头石墨容易结冻，调和松烟墨时如何维持墨色清润？",
            skillTitle: "冬夜研墨润笔法",
            skillSymbol: "pencil.and.outline",
            skillTint: .accent,
            dotTone: .pressed,
            review: .slightlyLacking
        ),
        AskHistoryItem(
            id: "forest",
            answerer: "雾生 为你解答",
            rankTitle: "上手匠人",
            askedAt: "10月09日",
            question: "晨起微雾未散，怎样在林间步道上寻找地衣和落叶的微细潮痕？",
            skillTitle: "晨雾林间寻迹",
            skillSymbol: "tree",
            skillTint: .accent,
            dotTone: .accent,
            review: .pending
        ),
        AskHistoryItem(
            id: "ledger",
            answerer: "素纸 为你解答",
            rankTitle: "搭手帮工",
            askedAt: "10月02日",
            question: "如何把一周里散落的灵感片段收成一条可回看的脉络？",
            skillTitle: "整理思绪便签",
            skillSymbol: "square.and.pencil",
            skillTint: .secondary,
            dotTone: .secondary,
            review: .satisfied
        ),
        AskHistoryItem(
            id: "tea-old",
            answerer: "夜山 为你解答",
            rankTitle: "门边学徒",
            askedAt: "9月28日",
            question: "秋夜温壶时，怎样听水沸三响而不惊扰案头静气？",
            skillTitle: "茶室品茗冲泡手记",
            skillSymbol: "cup.and.saucer",
            skillTint: .warm,
            dotTone: .warm,
            review: .verySatisfied
        ),
    ])
}
