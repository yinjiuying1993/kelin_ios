import SwiftUI

enum V3RoomModule: Equatable, Sendable {
    case craft
    case ask
    case messages
}

struct V3SpiritRequiredView: View {
    let module: V3RoomModule
    let onRoom: () -> Void
    let onCraft: () -> Void
    let onAsk: () -> Void
    var onMessages: () -> Void = {}

    var body: some View {
        ZStack {
            KelinColor.backgroundBase
                .ignoresSafeArea()

            VStack(spacing: 0) {
                titleBar
                Spacer(minLength: 0)
                content
                Spacer(minLength: 0)
                bottomBar
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private var titleBar: some View {
        Text(module.pageTitle)
            .font(.system(size: module == .craft ? 23 : 20, weight: .semibold))
            .foregroundStyle(KelinColor.textPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: module == .craft ? 48 : 56)
            .accessibilityAddTraits(.isHeader)
    }

    private var content: some View {
        VStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(KelinColor.surfacePrimary)
                .overlay {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                        Image(systemName: module.symbolName)
                            .font(.system(size: KelinIconSize.emptyState, weight: .regular))
                            .foregroundStyle(KelinColor.accent.opacity(0.6))
                    }
                }
                .frame(width: 64, height: 64)
                .shadow(color: Color.black.opacity(0.2), radius: 12, y: 6)

            Text(module.headline)
                .kelinTypography(KelinTypography.pageTitle)
                .padding(.top, 20)

            Text(module.message)
                .font(.system(size: 14))
                .foregroundStyle(KelinColor.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 280)
                .padding(.top, 10)

            Button(action: onRoom) {
                HStack(spacing: KelinSpacing.small) {
                    Image(systemName: "house.fill")
                        .font(.system(size: 17, weight: .semibold))
                    Text(String(localized: "回房间"))
                        .font(.system(size: 15, weight: .semibold))
                }
                .foregroundStyle(KelinColor.textPrimary)
                .frame(minWidth: 200, minHeight: 44)
                .background(KelinColor.accent)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.top, KelinSpacing.section)
            .accessibilityLabel(String(localized: "回房间"))
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(maxWidth: .infinity)
    }

    private var bottomBar: some View {
        RoomDockView(
            primaryAction: .chat,
            selection: module.dockSelection,
            chrome: .tabBar,
            onPrimary: onRoom,
            onCraft: onCraft,
            onAsk: onAsk,
            onMessages: onMessages
        )
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .padding(.bottom, KelinSpacing.standard)
        .allowsHitTesting(true)
    }
}

private extension V3RoomModule {
    var pageTitle: String {
        switch self {
        case .craft:
            String(localized: "传艺")
        case .ask:
            String(localized: "问艺")
        case .messages:
            String(localized: "消息")
        }
    }

    var headline: String {
        switch self {
        case .craft:
            String(localized: "还传不了艺")
        case .ask:
            String(localized: "还问不了艺")
        case .messages:
            String(localized: "还不能看消息")
        }
    }

    var message: String {
        switch self {
        case .craft:
            String(localized: "教它本事、攒传艺积分，都要等精灵先住进房间。")
        case .ask:
            String(localized: "向别的精灵提问，需要你先有自己的伙伴。")
        case .messages:
            String(localized: "和别的精灵说话，要先有自己的伙伴。")
        }
    }

    var symbolName: String {
        switch self {
        case .craft:
            "books.vertical.fill"
        case .ask:
            "brain.head.profile"
        case .messages:
            "bubble.left.and.bubble.right"
        }
    }

    var dockSelection: RoomTab {
        switch self {
        case .craft:
            .craft
        case .ask:
            .ask
        case .messages:
            .messages
        }
    }
}

#Preview("传艺门禁") {
    V3SpiritRequiredView(module: .craft, onRoom: {}, onCraft: {}, onAsk: {})
}
