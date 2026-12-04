import Foundation

enum RoomHotspot: String, CaseIterable, Equatable, Sendable {
    case spirit
    case paperNote
    case footprint
    case artifact
    case bookshelf
    case more
}

enum RoomHotspotAction: Equatable, Sendable {
    case showSpiritDialogue
    case openChat
    case openRecallGuide
    case showPaperNote
    case openSocial
    case openMemory
    case showMoreMenu
    case none
}

enum RoomHotspotRules {
    static let minimumTouchTarget: CGFloat = 44
    static let dockEntryCount = 3
    static let spiritDialogueTimeout: TimeInterval = 3.2

    static let moreMenuDestinations: [Route] = [.memory, .messages, .social, .settings]

    static let dialogueLines = [
        String(localized: "……你在看我吗？"),
        String(localized: "房间里很安静，但有你在就很安心。"),
        String(localized: "肚子有一点空……想听你说说话。"),
        String(localized: "门口的脚步声，是你回来的声音吗？"),
    ]

    static func action(for hotspot: RoomHotspot) -> RoomHotspotAction {
        switch hotspot {
        case .spirit:
            .showSpiritDialogue
        case .paperNote:
            .showPaperNote
        case .footprint:
            .openSocial
        case .artifact:
            .none
        case .bookshelf:
            .openMemory
        case .more:
            .showMoreMenu
        }
    }

    static func accessibilityLabel(for hotspot: RoomHotspot) -> String {
        switch hotspot {
        case .spirit:
            String(localized: "精灵")
        case .paperNote:
            String(localized: "地上字条")
        case .footprint:
            String(localized: "门口足迹")
        case .artifact:
            String(localized: "窗台物件：雨夜路灯")
        case .bookshelf:
            String(localized: "书架")
        case .more:
            String(localized: "更多")
        }
    }

    static func accessibilityHint(for hotspot: RoomHotspot) -> String {
        switch hotspot {
        case .spirit:
            String(localized: "进入对话")
        case .paperNote:
            String(localized: "打开这张字条")
        case .footprint:
            String(localized: "进入足迹")
        case .artifact:
            String(localized: "窗台上的物件")
        case .bookshelf:
            String(localized: "打开记忆")
        case .more:
            String(localized: "打开记忆和消息")
        }
    }
}

enum LostRecallGuide {
    static let title = String(localized: "叫它回来")
    static let message = String(localized: "可以叫它回来。")
    static let foodButton = String(localized: "叫它回来")
}

struct RoomSpiritTapSession: Equatable, Sendable {
    private(set) var tapCount = 0

    mutating func registerTap() -> RoomHotspotAction {
        tapCount += 1
        if tapCount >= 2 {
            tapCount = 0
            return .openChat
        }
        return .showSpiritDialogue
    }

    mutating func expireIfSingleTap() {
        if tapCount == 1 {
            tapCount = 0
        }
    }

    mutating func reset() {
        tapCount = 0
    }
}
