import SwiftUI

/// 全站统一返回按钮：accent chevron，可选上级页文案，最小 44pt 触控。
struct KelinBackButton: View {
    var title: String? = nil
    var accessibilityLabel: String = String(localized: "返回")
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: title == nil ? 0 : 2) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                if let title {
                    Text(title)
                        .font(.system(size: 16, weight: .regular))
                }
            }
            .foregroundStyle(KelinColor.accent)
            .frame(
                minWidth: KelinSize.minimumTouchTarget,
                minHeight: KelinSize.minimumTouchTarget,
                alignment: .leading
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.4)
        .accessibilityLabel(accessibilityLabel)
    }
}

/// 全站统一页头：左返回、中标题、右可选操作。
struct KelinPageHeader<Trailing: View>: View {
    var backTitle: String? = nil
    var backAccessibilityLabel: String?
    var backEnabled = true
    let onBack: () -> Void
    private let title: AnyView
    @ViewBuilder var trailing: () -> Trailing

    init(
        title: String,
        backTitle: String? = nil,
        backAccessibilityLabel: String? = nil,
        backEnabled: Bool = true,
        onBack: @escaping () -> Void,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.backTitle = backTitle
        self.backAccessibilityLabel = backAccessibilityLabel
        self.backEnabled = backEnabled
        self.onBack = onBack
        self.title = AnyView(
            Text(title)
                .font(KelinTypography.pageTitle.font)
                .foregroundStyle(KelinColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .accessibilityAddTraits(.isHeader)
        )
        self.trailing = trailing
    }

    init<Title: View>(
        backTitle: String? = nil,
        backAccessibilityLabel: String? = nil,
        backEnabled: Bool = true,
        onBack: @escaping () -> Void,
        @ViewBuilder title: () -> Title,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.backTitle = backTitle
        self.backAccessibilityLabel = backAccessibilityLabel
        self.backEnabled = backEnabled
        self.onBack = onBack
        self.title = AnyView(title())
        self.trailing = trailing
    }

    var body: some View {
        ZStack {
            title
                .frame(maxWidth: .infinity)

            HStack(spacing: 0) {
                KelinBackButton(
                    title: backTitle,
                    accessibilityLabel: resolvedBackAccessibilityLabel,
                    isEnabled: backEnabled,
                    action: onBack
                )
                Spacer(minLength: 0)
                trailing()
                    .frame(minHeight: KelinSize.minimumTouchTarget, alignment: .trailing)
            }
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: KelinSize.pageHeaderHeight)
    }

    private var resolvedBackAccessibilityLabel: String {
        if let backAccessibilityLabel {
            return backAccessibilityLabel
        }
        if let backTitle {
            return String(localized: "返回\(backTitle)")
        }
        return String(localized: "返回")
    }
}

extension KelinPageHeader where Trailing == EmptyView {
    init(
        title: String,
        backTitle: String? = nil,
        backAccessibilityLabel: String? = nil,
        backEnabled: Bool = true,
        onBack: @escaping () -> Void
    ) {
        self.init(
            title: title,
            backTitle: backTitle,
            backAccessibilityLabel: backAccessibilityLabel,
            backEnabled: backEnabled,
            onBack: onBack,
            trailing: { EmptyView() }
        )
    }
}
