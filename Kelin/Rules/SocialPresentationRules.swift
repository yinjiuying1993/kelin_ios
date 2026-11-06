import Foundation

enum SocialPeerKind: String, Equatable, Sendable {
    case npc
    case friend
}

enum SocialScreenPhase: Equatable, Sendable {
    case noFriends
    case friendsEmpty
    case unreadPostcard
}

enum SocialPresentationRules {
    static let sampleInviteCode = "ABCD2345"

    static func publicStatusLine(_ status: SpiritStatus) -> String {
        switch status {
        case .home:
            String(localized: "在家")
        case .study:
            String(localized: "求知")
        case .away:
            String(localized: "串门")
        case .lost:
            String(localized: "走丢")
        }
    }

    static func publicStageLine(_ stage: SpiritStage) -> String {
        switch stage {
        case .whelp:
            String(localized: "幼年")
        case .formed:
            String(localized: "成形")
        case .awake:
            String(localized: "觉醒")
        }
    }

    static func publicProfileLine(stage: SpiritStage, status: SpiritStatus) -> String {
        "\(publicStageLine(stage)) · \(publicStatusLine(status))"
    }

    static func screenTitle() -> String {
        String(localized: "足迹")
    }

    static func inboundTabTitle() -> String {
        String(localized: "来访的留言")
    }

    static func outboundTabTitle() -> String {
        String(localized: "它访问过的")
    }

    static func outgoingCardTitle() -> String {
        String(localized: "待出门的留言卡")
    }

    static func outgoingCardSubtitle() -> String {
        String(localized: "准备好心意 · 下次出门会自动捎上")
    }

    static func writeCardTitle() -> String {
        String(localized: "写一张")
    }

    static func replyCardTitle() -> String {
        String(localized: "回一张卡")
    }

    static func footprintFooter() -> String {
        String(localized: "每次串门都是一次独立的遇见 · 静候回音")
    }

    static func footprintStageBadge(_ stage: SpiritStage) -> String {
        switch stage {
        case .whelp:
            String(localized: "幼灵")
        case .formed:
            String(localized: "成形")
        case .awake:
            String(localized: "觉醒")
        }
    }

    static func inviteLabel() -> String {
        String(localized: "你的灵体邀请码")
    }

    static func emptyFootprintsTitle() -> String {
        String(localized: "门口还没有新的足迹")
    }

    static func emptyFootprintsBody() -> String {
        String(localized: "当雾生夜行归来，或有其他灵体路过时，会在此留下微光与明信片。")
    }

    static func noFriendsCopy() -> String {
        String(localized: "它仍会遇到雾里的那只。")
    }

    static func visitOffCopy() -> String {
        String(localized: "它仍可以去官方精灵那里，但不会进入朋友房间。")
    }

    static func unfriendTitle() -> String {
        String(localized: "不再让它们来往？")
    }

    static func unfriendMessage() -> String {
        String(localized: "已有明信片仍会保留。")
    }

    static func unfriendAction() -> String {
        String(localized: "解除")
    }

    static func normalizeInviteCode(_ raw: String) -> String {
        raw.replacingOccurrences(of: " ", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
    }

    static func validateInviteCode(_ raw: String, selfCode: String) throws -> String {
        let normalized = normalizeInviteCode(raw)
        guard !normalized.isEmpty else {
            throw AppError.invalidInput(craftFieldKey: nil)
        }
        guard normalized != normalizeInviteCode(selfCode) else {
            throw AppError.invalidInput(craftFieldKey: nil)
        }
        return normalized
    }
}
