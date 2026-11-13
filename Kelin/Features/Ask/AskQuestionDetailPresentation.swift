import Foundation

enum AskDetailUserPhase: Equatable, Sendable {
    case initial
    case followUp
}

enum AskDetailSpiritReplyKind: Equatable, Sendable {
    case firstAnswer
    case continuation
}

struct AskDetailUserTurn: Equatable, Sendable {
    var phase: AskDetailUserPhase
    var text: String
}

struct AskDetailSpiritTurn: Equatable, Sendable {
    var answererName: String
    var spiritPublicID: UUID?
    var replyKind: AskDetailSpiritReplyKind
    var skillTitle: String?
    var skillSubtitle: String?
    var rankTitle: String?
    var skillSymbol: String
    var trailingTime: String
    var paragraphs: [String]
}

enum AskDetailTurn: Equatable, Sendable {
    case user(AskDetailUserTurn)
    case spirit(AskDetailSpiritTurn)
}

struct AskDetailLetter: Equatable, Sendable {
    var title: String
    var body: String
    var readNote: String
    var sealNote: String
}

struct AskDetailReviewLocked: Equatable, Sendable {
    var ratingTitle: String
    var experienceNote: String
    var imprintNote: String
    var letter: AskDetailLetter?
}

struct AskQuestionDetailContent: Equatable, Sendable {
    var id: String
    var sceneBadge: String
    var turns: [AskDetailTurn]
    var reviewLocked: AskDetailReviewLocked?
    var isReviewPending: Bool
    var footnote: String
    var official = false

    static func forRecord(id: String) -> AskQuestionDetailContent? {
        if id == "rain" {
            return rainSample
        }
        guard let item = AskHistoryBoard.sample.items.first(where: { $0.id == id }) else {
            return nil
        }
        return synthesized(from: item)
    }

    private static let rainSample = AskQuestionDetailContent(
        id: "rain",
        sceneBadge: String(localized: "暴雨之夜 · 连贯指引"),
        turns: [
            .user(
                AskDetailUserTurn(
                    phase: .initial,
                    text: String(
                        localized:
                            "今天下暴雨，路灯的光晕在积水里全散开了，这种情况下该怎么观察光线的明暗层次来判断雨势？"
                    )
                )
            ),
            .spirit(
                AskDetailSpiritTurn(
                    answererName: String(localized: "雾生"),
                    spiritPublicID: AskSpiritPublicID.mockID(forSpiritName: String(localized: "雾生")),
                    replyKind: .firstAnswer,
                    skillTitle: String(localized: "辨认雨夜的光"),
                    skillSubtitle: nil,
                    rankTitle: String(localized: "上手匠人"),
                    skillSymbol: "drop.fill",
                    trailingTime: String(localized: "首答"),
                    paragraphs: [
                        String(
                            localized:
                                "别直接看路灯本身，水汽太重时，灯芯早就被漫射吞噬了。你要低头，看积水倒影的最外侧那一圈「毛边」。"
                        ),
                        String(
                            localized:
                                "细雨如丝时，光晕边缘像研磨均匀的黛粉，波纹极密且浅；一旦雨势转急，粗重的雨滴砸碎镜面，光芒不再是成片的晕染，而是会分裂成一颗颗炸开的金星。"
                        ),
                    ]
                )
            ),
            .user(
                AskDetailUserTurn(
                    phase: .followUp,
                    text: String(localized: "如果遇到风大水面晃动得很厉害，波纹乱掉的时候又该看哪里？")
                )
            ),
            .spirit(
                AskDetailSpiritTurn(
                    answererName: String(localized: "雾生"),
                    spiritPublicID: AskSpiritPublicID.mockID(forSpiritName: String(localized: "雾生")),
                    replyKind: .continuation,
                    skillTitle: nil,
                    skillSubtitle: String(localized: "深研微光心境"),
                    rankTitle: nil,
                    skillSymbol: "drop.fill",
                    trailingTime: String(localized: "刚刚"),
                    paragraphs: [
                        String(
                            localized:
                                "风急浪乱时，不能看开阔处细碎的水纹，要退一步找背风处屋檐遮挡下的稳定积水凹槽。"
                        ),
                        String(
                            localized:
                                "那里暗部最聚光，水面即使受风吹动也会保留一小块紧致的镜面核。明暗交界跳跃的频率越高，风暴就正值极盛；等核心光斑重现圆润闭环，便是风停雨霁的信号。"
                        ),
                    ]
                )
            ),
        ],
        reviewLocked: AskDetailReviewLocked(
            ratingTitle: String(localized: "满意"),
            experienceNote: String(localized: "历练 +1"),
            imprintNote: String(localized: "为精灵的《辨认雨夜的光》沉淀 1 次历练印记"),
            letter: AskDetailLetter(
                title: String(localized: "已留信笺 · 深夜书匣"),
                body: String(
                    localized:
                        "「昨晚按你说的看了积水外圈的波纹毛边，真的分清了急雨和歇雨。谢谢你的见闻。」"
                ),
                readNote: String(localized: "雾生将于今夜静读"),
                sealNote: String(localized: "已封存")
            )
        ),
        isReviewPending: false,
        footnote: String(
            localized: "本次多轮解答已收录至全部问答历史 · 点击精灵名可查看公开技能"
        )
    )

    private static func synthesized(from item: AskHistoryItem) -> AskQuestionDetailContent {
        let answerer = AskBoard.answererName(from: item.answerer)
        let pending = item.review == .pending
        let reviewLocked: AskDetailReviewLocked? = pending ? nil : lockedReview(for: item, answerer: answerer)

        return AskQuestionDetailContent(
            id: item.id,
            sceneBadge: String(localized: "\(item.askedAt) · 问答归档"),
            turns: [
                .user(AskDetailUserTurn(phase: .initial, text: item.question)),
                .spirit(
                    AskDetailSpiritTurn(
                        answererName: answerer,
                        spiritPublicID: AskSpiritPublicID.mockID(forSpiritName: answerer),
                        replyKind: .firstAnswer,
                        skillTitle: item.skillTitle,
                        skillSubtitle: nil,
                        rankTitle: item.rankTitle,
                        skillSymbol: item.skillSymbol,
                        trailingTime: String(localized: "首答"),
                        paragraphs: [
                            String(
                                localized:
                                    "我是根据《\(item.skillTitle)》里的见闻与你印证的。你问到的细节，可以先从环境里最稳定的一处暗部边界开始观察。"
                            ),
                        ]
                    )
                ),
            ],
            reviewLocked: reviewLocked,
            isReviewPending: pending,
            footnote: String(localized: "本次解答已收录至全部问答历史 · 点击精灵名可查看公开技能")
        )
    }

    private static func lockedReview(for item: AskHistoryItem, answerer: String) -> AskDetailReviewLocked {
        let rating: String = switch item.review {
        case .pending:
            String(localized: "待评价")
        case .verySatisfied:
            String(localized: "非常满意")
        case .satisfied:
            String(localized: "满意")
        case .slightlyLacking:
            String(localized: "略有欠缺")
        }
        return AskDetailReviewLocked(
            ratingTitle: rating,
            experienceNote: String(localized: "历练 +1"),
            imprintNote: String(localized: "为精灵的《\(item.skillTitle)》沉淀 1 次历练印记"),
            letter: nil
        )
    }
}
