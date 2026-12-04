import SwiftUI

enum KelinEmptyIconStyle {
    /// 64×64 圆角底 + 描边，用于整页空态（记忆 / 门禁）。
    case tile
    /// 圆形浅底，用于卡片内空态（往来）。
    case soft
    /// 仅图标，用于轻量内嵌空态（聊天）。
    case plain
}

/// 全站统一空态：可选图标/自定义插画、主文案、次文案、可选主按钮。
struct KelinEmptyState<Illustration: View>: View {
    private let illustration: Illustration
    private let showsIllustration: Bool
    private let title: String
    private let message: String?
    private let actionTitle: String?
    private let actionSystemImage: String?
    private let action: (() -> Void)?

    init(
        title: String,
        message: String? = nil,
        actionTitle: String? = nil,
        actionSystemImage: String? = nil,
        action: (() -> Void)? = nil,
        @ViewBuilder illustration: () -> Illustration
    ) {
        self.illustration = illustration()
        self.showsIllustration = true
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.actionSystemImage = actionSystemImage
        self.action = action
    }

    fileprivate init(
        title: String,
        message: String?,
        actionTitle: String?,
        actionSystemImage: String?,
        action: (() -> Void)?,
        showsIllustration: Bool,
        illustration: Illustration
    ) {
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.actionSystemImage = actionSystemImage
        self.action = action
        self.showsIllustration = showsIllustration
        self.illustration = illustration
    }

    var body: some View {
        VStack(spacing: 0) {
            if showsIllustration {
                illustration
            }

            Text(title)
                .kelinTypography(KelinTypography.pageTitle)
                .multilineTextAlignment(.center)
                .padding(.top, showsIllustration ? 20 : 0)

            if let message {
                Text(message)
                    .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 280)
                    .padding(.top, 10)
            }

            if let actionTitle, let action {
                Button(action: action) {
                    HStack(spacing: KelinSpacing.small) {
                        if let actionSystemImage {
                            Image(systemName: actionSystemImage)
                                .font(.system(size: 17, weight: .semibold))
                        }
                        Text(actionTitle)
                            .kelinFont(KelinTypography.body)
                    }
                    .foregroundStyle(KelinColor.textPrimary)
                    .frame(minWidth: 200, minHeight: KelinSize.minimumTouchTarget)
                    .padding(.horizontal, KelinSpacing.standard)
                    .background(KelinColor.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.top, KelinSpacing.section)
                .accessibilityLabel(actionTitle)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }
}

extension KelinEmptyState where Illustration == KelinEmptyStateSymbol {
    init(
        systemImage: String,
        iconStyle: KelinEmptyIconStyle = .tile,
        title: String,
        message: String? = nil,
        actionTitle: String? = nil,
        actionSystemImage: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.init(
            title: title,
            message: message,
            actionTitle: actionTitle,
            actionSystemImage: actionSystemImage,
            action: action,
            illustration: {
                KelinEmptyStateSymbol(systemImage: systemImage, style: iconStyle)
            }
        )
    }
}

extension KelinEmptyState where Illustration == EmptyView {
    init(
        title: String,
        message: String? = nil,
        actionTitle: String? = nil,
        actionSystemImage: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.init(
            title: title,
            message: message,
            actionTitle: actionTitle,
            actionSystemImage: actionSystemImage,
            action: action,
            showsIllustration: false,
            illustration: EmptyView()
        )
    }
}

struct KelinEmptyStateSymbol: View {
    let systemImage: String
    var style: KelinEmptyIconStyle = .tile

    var body: some View {
        switch style {
        case .tile:
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(KelinColor.surfacePrimary)
                .overlay {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                        Image(systemName: systemImage)
                            .font(.system(size: KelinIconSize.emptyState, weight: .regular))
                            .foregroundStyle(KelinColor.accent.opacity(0.6))
                    }
                }
                .frame(width: 64, height: 64)
                .shadow(color: Color.black.opacity(0.2), radius: 12, y: 6)
                .accessibilityHidden(true)

        case .soft:
            Image(systemName: systemImage)
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(KelinColor.accent.opacity(0.85))
                .frame(width: 48, height: 48)
                .background(KelinColor.accentSurface.opacity(0.8))
                .clipShape(Circle())
                .accessibilityHidden(true)

        case .plain:
            Image(systemName: systemImage)
                .font(.system(size: KelinIconSize.emptyState))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                .accessibilityHidden(true)
        }
    }
}
