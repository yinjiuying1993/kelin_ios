import Foundation

enum RoomMoreMenuDestination: Equatable, Sendable {
    case memory
    case messages
    case social
    case settings

    var route: Route {
        switch self {
        case .memory:
            .memory
        case .messages:
            .messages
        case .social:
            .social
        case .settings:
            .settings
        }
    }
}

enum RoomMoreMenuTint: Equatable, Sendable {
    case accent
    case cold
    case warm
    case secondary
}

struct RoomMoreMenuRow: Equatable, Sendable, Identifiable {
    let destination: RoomMoreMenuDestination
    let title: String
    let subtitle: String
    let symbolName: String
    let tint: RoomMoreMenuTint
    let showsIndicator: Bool

    var id: RoomMoreMenuDestination { destination }
}

struct RoomMoreMenuModel: Equatable, Sendable {
    static let drawerWidth: CGFloat = 292

    let spiritName: String
    let stageTitle: String
    let inviteCode: String
    let companionDayText: String
    let avatarURL: String?
    let rows: [RoomMoreMenuRow]
}

enum RoomMoreMenuRules {
    static func make(
        spirit: Spirit,
        latestMemories: [MemorySummary],
        now: Date = Date(),
        calendar: Calendar = .current,
        displayName: String? = nil,
        avatarURL: String? = nil
    ) -> RoomMoreMenuModel {
        let shownName = displayName?.trimmingCharacters(in: .whitespacesAndNewlines)
        return RoomMoreMenuModel(
            spiritName: (shownName?.isEmpty == false ? shownName : nil) ?? spirit.name,
            stageTitle: stageTitle(spirit.stage),
            inviteCode: spirit.inviteCode,
            companionDayText: companionDayText(
                createdAt: spirit.createdAt,
                now: now,
                calendar: calendar
            ),
            avatarURL: avatarURL,
            rows: [
                memoryRow(from: latestMemories),
                messagesRow,
                footprintsRow,
                settingsRow,
            ]
        )
    }

    static func destinations(in model: RoomMoreMenuModel) -> [Route] {
        model.rows.map(\.destination.route)
    }

    private static func stageTitle(_ stage: SpiritStage) -> String {
        switch stage {
        case .whelp:
            String(localized: "幼灵")
        case .formed:
            String(localized: "成形期")
        case .awake:
            String(localized: "觉醒")
        }
    }

    private static func companionDayText(createdAt: Date, now: Date, calendar: Calendar) -> String {
        let start = calendar.startOfDay(for: createdAt)
        let end = calendar.startOfDay(for: now)
        let days = max(calendar.dateComponents([.day], from: start, to: end).day ?? 0, 0) + 1
        return String(localized: "相伴第 \(days) 天")
    }

    private static func memoryRow(from memories: [MemorySummary]) -> RoomMoreMenuRow {
        let summaries = memories
            .filter { $0.status != "sealed" && $0.status != "deleted" }
            .prefix(3)
            .map(\.summary)
            .filter { !$0.isEmpty }

        return RoomMoreMenuRow(
            destination: .memory,
            title: String(localized: "记忆"),
            subtitle: summaries.isEmpty
                ? String(localized: "还没有刻痕")
                : summaries.joined(separator: " · "),
            symbolName: "brain.head.profile",
            tint: .accent,
            showsIndicator: !summaries.isEmpty
        )
    }

    private static var messagesRow: RoomMoreMenuRow {
        RoomMoreMenuRow(
            destination: .messages,
            title: String(localized: "消息"),
            subtitle: String(localized: "和别的精灵说话"),
            symbolName: "bubble.left.and.bubble.right",
            tint: .warm,
            showsIndicator: false
        )
    }

    private static var footprintsRow: RoomMoreMenuRow {
        RoomMoreMenuRow(
            destination: .social,
            title: String(localized: "足迹"),
            subtitle: String(localized: "来访与留言"),
            symbolName: "figure.walk",
            tint: .cold,
            showsIndicator: false
        )
    }

    private static var settingsRow: RoomMoreMenuRow {
        RoomMoreMenuRow(
            destination: .settings,
            title: String(localized: "设置"),
            subtitle: String(localized: "通知 · 播报 · 数据管理"),
            symbolName: "gearshape.fill",
            tint: .secondary,
            showsIndicator: false
        )
    }
}
