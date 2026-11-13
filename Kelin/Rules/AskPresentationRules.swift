import Foundation

enum AskPresentationRules {
    /// 问艺记录上的 `official` 为 true，或没有 `spirit_id` 时，不打开精灵聊天。
    static func showsSpiritChatButton(
        hasSpirit: Bool,
        viewerSpiritID: UUID?,
        profileSpiritID: String?,
        isOfficial: Bool
    ) -> Bool {
        guard hasSpirit, !isOfficial, let profileSpiritID, let viewerSpiritID,
              let profileID = UUID(uuidString: profileSpiritID) else {
            return false
        }
        return viewerSpiritID != profileID
    }

    static func apiView(for filter: AskHistoryFilter) -> String {
        switch filter {
        case .all:
            "all"
        case .reviewed:
            "rated"
        case .pending:
            "unrated"
        }
    }

    static func mapRecentRecord(_ record: AskQuestionRecord) -> AskRecord {
        let tone = answererTone(spiritName: record.spiritName)
        return AskRecord(
            id: record.id.uuidString.lowercased(),
            spiritID: record.spiritID?.uuidString.lowercased(),
            official: record.official,
            answerer: String(localized: "\(record.spiritName) 为你解答"),
            tone: tone,
            rankTitle: record.rankName ?? String(localized: "门边学徒"),
            askedAt: "",
            question: record.question,
            skillTitle: record.skillTitle,
            review: mapAskReview(rated: record.rated, rating: record.rating)
        )
    }

    static func mapHistoryItem(_ record: AskQuestionRecord) -> AskHistoryItem {
        let dotTone = historyTone(spiritName: record.spiritName)
        return AskHistoryItem(
            id: record.id.uuidString.lowercased(),
            answerer: String(localized: "\(record.spiritName) 为你解答"),
            rankTitle: record.rankName ?? String(localized: "门边学徒"),
            askedAt: "",
            question: record.question,
            skillTitle: record.skillTitle,
            skillSymbol: "book.closed",
            skillTint: dotTone,
            dotTone: dotTone,
            review: mapHistoryReview(rated: record.rated, rating: record.rating)
        )
    }

    private static func mapAskReview(rated: Bool, rating: String?) -> AskReview {
        guard rated, let rating else { return .pending }
        return .pleased(rating)
    }

    private static func mapHistoryReview(rated: Bool, rating: String?) -> AskHistoryReviewStatus {
        guard rated, let rating else { return .pending }
        switch rating {
        case "非常满意":
            return .verySatisfied
        case "满意":
            return .satisfied
        case "不满意":
            return .slightlyLacking
        default:
            return .pending
        }
    }

    private static func answererTone(spiritName: String) -> AskAnswererTone {
        switch stableBucket(spiritName) % 3 {
        case 0:
            return .accent
        case 1:
            return .warm
        default:
            return .cold
        }
    }

    private static func historyTone(spiritName: String) -> AskHistoryAnswererTone {
        switch stableBucket(spiritName) % 5 {
        case 0:
            return .accent
        case 1:
            return .warm
        case 2:
            return .cold
        case 3:
            return .secondary
        default:
            return .pressed
        }
    }

    private static func stableBucket(_ value: String) -> Int {
        abs(value.hashValue)
    }
}
