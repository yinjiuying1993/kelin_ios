import SwiftUI

enum RoomDockChrome: Equatable, Sendable {
    case elevated
    case tabBar
}

struct RoomDockView: View {
    let primaryAction: RoomDockAction
    var selection: RoomTab = .speak
    var chrome: RoomDockChrome = .elevated
    let onPrimary: () -> Void
    let onCraft: () -> Void
    let onAsk: () -> Void
    var onMessages: () -> Void = {}
    var unreadCount = 0

    var body: some View {
        HStack(spacing: 0) {
            dockButton(
                title: leadingTitle,
                systemImage: leadingSymbol,
                isPrimary: isTabPrimary(.speak),
                action: leadingAction
            )
            dockDivider
            dockButton(
                title: String(localized: "传艺"),
                systemImage: "sparkles",
                isPrimary: isTabPrimary(.craft),
                action: onCraft
            )
            dockDivider
            dockButton(
                title: String(localized: "问艺"),
                systemImage: "brain.head.profile",
                isPrimary: isTabPrimary(.ask),
                action: onAsk
            )
            dockDivider
            dockButton(
                title: String(localized: "消息"),
                systemImage: "bubble.left.and.bubble.right",
                isPrimary: isTabPrimary(.messages),
                badge: unreadBadge,
                action: onMessages
            )
        }
        .frame(maxWidth: KelinLayout.standardContentWidth)
        .frame(height: KelinSize.roomActionDockHeight)
        .background(dockBackground)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.large))
        .overlay {
            RoundedRectangle(cornerRadius: KelinRadius.large)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: .black.opacity(chrome == .tabBar ? 0.25 : 0.5), radius: chrome == .tabBar ? 12 : 16, y: chrome == .tabBar ? -2 : 8)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var dockBackground: some View {
        switch chrome {
        case .elevated:
            ZStack {
                KelinColor.surfacePrimary.opacity(0.95)
                Rectangle().fill(.ultraThinMaterial)
            }
        case .tabBar:
            ZStack {
                KelinColor.backgroundBase.opacity(0.88)
                Rectangle().fill(.ultraThinMaterial)
            }
        }
    }

    private var isLeadingPrimary: Bool {
        switch primaryAction {
        case .chat, .recall, .history:
            true
        case .social:
            false
        }
    }

    private var leadingTitle: String {
        switch primaryAction {
        case .chat, .social:
            String(localized: "房间")
        case .recall:
            String(localized: "叫它回来")
        case .history:
            String(localized: "查看历史")
        }
    }

    private var leadingSymbol: String {
        switch primaryAction {
        case .chat, .social:
            "house.fill"
        case .history:
            "bubble.left.fill"
        case .recall:
            "sparkles"
        }
    }

    private var leadingAction: () -> Void {
        onPrimary
    }

    private func isTabPrimary(_ tab: RoomTab) -> Bool {
        switch tab {
        case .speak:
            selection == .speak && isLeadingPrimary
        case .craft:
            selection == .craft
        case .ask:
            selection == .ask
        case .messages:
            selection == .messages
        }
    }

    private var dockDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.05))
            .frame(width: 1, height: 24)
    }

    private var unreadBadge: String? {
        guard unreadCount > 0 else { return nil }
        return unreadCount > 99 ? "99+" : "\(unreadCount)"
    }

    private func dockButton(
        title: String,
        systemImage: String,
        isPrimary: Bool,
        badge: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ZStack {
                if isPrimary {
                    RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous)
                        .fill(KelinColor.accentSurface.opacity(0.42))
                        .overlay {
                            RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous)
                                .stroke(KelinColor.accent.opacity(0.3), lineWidth: 1)
                        }
                        .shadow(color: KelinColor.accent.opacity(0.2), radius: 6)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                }

                VStack(spacing: 3) {
                    Image(systemName: systemImage)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(isPrimary ? KelinColor.accent : KelinColor.textSecondary)
                        .overlay(alignment: .topTrailing) {
                            if let badge {
                                Text(badge)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(KelinColor.textPrimary)
                                    .padding(.horizontal, 4)
                                    .frame(minWidth: 16, minHeight: 16)
                                    .background(KelinColor.accent)
                                    .clipShape(Capsule())
                                    .overlay {
                                        Capsule().stroke(KelinColor.backgroundBase, lineWidth: 2)
                                    }
                                    .fixedSize()
                                    .offset(x: 10, y: -6)
                                    .accessibilityLabel(String(localized: "未读 \(badge)"))
                            }
                        }

                    Text(title)
                        .font(.system(size: 11, weight: isPrimary ? .semibold : .medium))
                        .foregroundStyle(isPrimary ? Color.white : KelinColor.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(maxWidth: .infinity, minHeight: KelinSize.minimumTouchTarget)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityHint(String(localized: "房间底部动作"))
    }
}
