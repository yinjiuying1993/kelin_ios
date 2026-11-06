import Foundation

struct SocialPeerFixture: Equatable, Sendable, Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let kind: SocialPeerKind
    let symbol: String
    let tint: SocialPeerTint
}

enum SocialPeerTint: Equatable, Sendable {
    case accent
    case warm
    case cold
}

struct SocialPostcardFixture: Equatable, Sendable, Identifiable {
    let id: UUID
    let senderTitle: String
    let timeLabel: String
    let body: String
    var isUnread: Bool
    var stageTitle: String?
    var isNpc: Bool
}

enum SocialDraftFixtures {
    static let emptyVisitsLabel = String(localized: "暂无记录")
    static let latestVisitsTitle = String(localized: "最新来访")
    static let lastNightTitle = String(localized: "昨夜")
    static let friendsSectionTitle = String(localized: "认识的灵")
    static let allowVisitsTitle = String(localized: "允许来访")
    static let allowVisitsSubtitle = String(localized: "允许其他灵体留下足迹与信件")
    static let enterFriendCodeTitle = String(localized: "输入好友邀请码")
    static let postcardReplyTitle = String(localized: "回应")

    static let npcPeers: [SocialPeerFixture] = [
        SocialPeerFixture(
            id: "npc.mist",
            title: String(localized: "雾里的那只"),
            subtitle: "",
            kind: .npc,
            symbol: "aqi.medium",
            tint: .accent
        ),
        SocialPeerFixture(
            id: "npc.lamp",
            title: String(localized: "守灯的那只"),
            subtitle: "",
            kind: .npc,
            symbol: "light.max",
            tint: .warm
        ),
        SocialPeerFixture(
            id: "npc.overcast",
            title: String(localized: "阴天收集者"),
            subtitle: "",
            kind: .npc,
            symbol: "cloud",
            tint: .cold
        ),
    ]

    static let friendPeers: [SocialPeerFixture] = [
        SocialPeerFixture(
            id: "friend.lamp",
            title: String(localized: "守灯的那只"),
            subtitle: SocialPresentationRules.publicProfileLine(stage: .formed, status: .home),
            kind: .friend,
            symbol: "light.max",
            tint: .warm
        ),
        SocialPeerFixture(
            id: "friend.overcast",
            title: String(localized: "阴天收集者"),
            subtitle: SocialPresentationRules.publicProfileLine(stage: .whelp, status: .away),
            kind: .friend,
            symbol: "cloud",
            tint: .cold
        ),
    ]

    static let unreadPostcard = SocialPostcardFixture(
        id: UUID(uuidString: "40000000-0000-4000-8000-000000000001")!,
        senderTitle: String(localized: "雾里的那只"),
        timeLabel: "02:14",
        body: String(localized: "“它们家太亮，我站在门外看了一会儿。”"),
        isUnread: true,
        stageTitle: String(localized: "成形期"),
        isNpc: false
    )

    static let inboundVisits: [FootprintVisitCard] = [
        FootprintVisitCard(
            id: "inbound.mist",
            lane: .inbound,
            symbolName: "aqi.medium",
            symbolTint: .cold,
            title: String(localized: "雾里的那只"),
            stage: String(localized: "成形期"),
            timeLabel: String(localized: "昨夜 23:40"),
            encounterBadge: nil,
            showsUnread: true,
            quote: String(localized: "“它们家太亮，我站在门外看了一会儿。留了一枚窗台捡到的冷石给你。”"),
            quoteEmphasized: true,
            sentCaption: nil,
            voice: FootprintVoiceMemo(
                duration: "0:18",
                title: String(localized: "门廊风声"),
                caption: String(localized: "微语")
            ),
            token: FootprintToken(
                title: String(localized: "信物 · 窗台冷石"),
                subtitle: String(localized: "带着细碎的夜气与露水痕迹")
            ),
            replyHint: String(localized: "可让灵体下次出游捎去回礼"),
            replyTitle: SocialPresentationRules.replyCardTitle(),
            statusLine: nil,
            quietLine: nil,
            echoCaption: nil,
            echoBody: nil,
            waitingLine: nil,
            postcardID: nil
        ),
        FootprintVisitCard(
            id: "inbound.scholar",
            lane: .inbound,
            symbolName: "book.closed",
            symbolTint: .secondary,
            title: String(localized: "守夜学者"),
            stage: String(localized: "觉醒期"),
            timeLabel: String(localized: "前天 03:15"),
            encounterBadge: nil,
            showsUnread: false,
            quote: String(localized: "“夜里起风了，顺路经过你窗台，留下了一片深林落叶。”"),
            quoteEmphasized: false,
            sentCaption: nil,
            voice: nil,
            token: nil,
            replyHint: nil,
            replyTitle: nil,
            statusLine: String(localized: "已托它带回一张「茶室剪影」卡片"),
            quietLine: nil,
            echoCaption: nil,
            echoBody: nil,
            waitingLine: nil,
            postcardID: nil
        ),
        FootprintVisitCard(
            id: "inbound.crane",
            lane: .inbound,
            symbolName: "hare",
            symbolTint: .warm,
            title: String(localized: "纸鹤栖息处"),
            stage: String(localized: "初生期"),
            timeLabel: nil,
            encounterBadge: String(localized: "浅浅偶遇"),
            showsUnread: false,
            quote: String(localized: "“漫步经过，留下了一道浅浅的微光。”"),
            quoteEmphasized: false,
            sentCaption: nil,
            voice: nil,
            token: nil,
            replyHint: nil,
            replyTitle: nil,
            statusLine: nil,
            quietLine: String(localized: "自然游弋的精灵，无需负担回礼"),
            echoCaption: nil,
            echoBody: nil,
            waitingLine: nil,
            postcardID: nil
        ),
    ]

    static let outboundVisits: [FootprintVisitCard] = [
        FootprintVisitCard(
            id: "outbound.lamp",
            lane: .outbound,
            symbolName: "location",
            symbolTint: .accent,
            title: String(localized: "去了「守灯的那只」家"),
            stage: String(localized: "觉醒期"),
            timeLabel: String(localized: "昨天 19:20"),
            encounterBadge: nil,
            showsUnread: false,
            quote: "",
            quoteEmphasized: false,
            sentCaption: nil,
            voice: nil,
            token: nil,
            replyHint: nil,
            replyTitle: nil,
            statusLine: String(localized: "已经带回「温声」"),
            quietLine: nil,
            echoCaption: String(localized: "对方灵体带回的温声"),
            echoBody: String(localized: "“我这里刚起雾。它在你檐角坐了很久，喝了半盏冷茶才回去。”"),
            expandsReply: true,
            waitingLine: nil,
            postcardID: nil
        ),
        FootprintVisitCard(
            id: "outbound.overcast",
            lane: .outbound,
            symbolName: "cloud",
            symbolTint: .secondary,
            title: String(localized: "去了「阴天收集者」家"),
            stage: String(localized: "成形期"),
            timeLabel: String(localized: "前天 14:10"),
            encounterBadge: nil,
            showsUnread: false,
            quote: "",
            quoteEmphasized: false,
            sentCaption: nil,
            voice: nil,
            token: nil,
            replyHint: nil,
            replyTitle: nil,
            statusLine: nil,
            quietLine: nil,
            echoCaption: nil,
            echoBody: nil,
            waitingLine: String(localized: "对方尚未拆开 · 静候回声"),
            postcardID: nil
        ),
    ]
}

enum FootprintLane: Equatable, Sendable {
    case inbound
    case outbound
}

enum FootprintSymbolTint: Equatable, Sendable {
    case accent
    case warm
    case cold
    case secondary
}

struct FootprintVoiceMemo: Equatable, Sendable {
    let duration: String
    let title: String
    let caption: String
    var playbackURL: URL? = nil
}

struct FootprintToken: Equatable, Sendable {
    let title: String
    let subtitle: String
    var imageURL: URL? = nil
}

struct FootprintVisitCard: Equatable, Sendable, Identifiable {
    let id: String
    let lane: FootprintLane
    let symbolName: String
    let symbolTint: FootprintSymbolTint
    let title: String
    let stage: String?
    let timeLabel: String?
    let encounterBadge: String?
    var showsUnread: Bool
    let quote: String
    let quoteEmphasized: Bool
    let sentCaption: String?
    let voice: FootprintVoiceMemo?
    let token: FootprintToken?
    let replyHint: String?
    let replyTitle: String?
    let statusLine: String?
    let quietLine: String?
    var echoCaption: String?
    var echoBody: String?
    var replyVoice: FootprintVoiceMemo? = nil
    var replyToken: FootprintToken? = nil
    var expandsReply: Bool = false
    let waitingLine: String?
    let postcardID: UUID?
}

extension FootprintVisitCard {
    init(postcard: SocialPostcardFixture) {
        self.init(
            id: postcard.id.uuidString,
            lane: .inbound,
            symbolName: postcard.isNpc ? "hare" : "aqi.medium",
            symbolTint: postcard.isNpc ? .warm : .cold,
            title: postcard.senderTitle,
            stage: postcard.stageTitle,
            timeLabel: postcard.timeLabel,
            encounterBadge: postcard.isNpc ? String(localized: "浅浅偶遇") : nil,
            showsUnread: postcard.isUnread,
            quote: postcard.body,
            quoteEmphasized: postcard.isUnread,
            sentCaption: nil,
            voice: nil,
            token: nil,
            replyHint: postcard.isUnread ? String(localized: "可让灵体下次出游捎去回礼") : nil,
            replyTitle: postcard.isUnread ? SocialPresentationRules.replyCardTitle() : nil,
            statusLine: nil,
            quietLine: postcard.isNpc ? String(localized: "自然游弋的精灵，无需负担回礼") : nil,
            echoCaption: nil,
            echoBody: nil,
            waitingLine: nil,
            postcardID: postcard.id
        )
    }
}
