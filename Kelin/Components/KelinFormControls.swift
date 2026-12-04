import SwiftUI

/// 统一输入框外壳：surfaceSecondary、小圆角、可选聚焦/校验描边，最小高度 48。
struct KelinInputChrome: ViewModifier {
    var minHeight: CGFloat = KelinSize.inputMinimumHeight
    var isFocused = false
    var isInvalid = false
    var alignment: Alignment = .topLeading

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: alignment)
            .background(KelinColor.surfaceSecondary)
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            }
    }

    private var borderColor: Color {
        if isInvalid {
            return KelinColor.danger.opacity(0.85)
        }
        if isFocused {
            return KelinColor.accent.opacity(0.55)
        }
        return KelinColor.borderSubtle
    }
}

extension View {
    func kelinInputChrome(
        minHeight: CGFloat = KelinSize.inputMinimumHeight,
        isFocused: Bool = false,
        isInvalid: Bool = false,
        alignment: Alignment = .topLeading
    ) -> some View {
        modifier(
            KelinInputChrome(
                minHeight: minHeight,
                isFocused: isFocused,
                isInvalid: isInvalid,
                alignment: alignment
            )
        )
    }
}

/// 设置类列表行：标题、可选右侧说明、可选 chevron / 自定义 trailing。
struct KelinListRow<Trailing: View>: View {
    let title: String
    var titleColor: Color = KelinColor.textPrimary
    var value: String? = nil
    var showsChevron = false
    var minHeight: CGFloat = KelinSize.settingsRowHeight
    var action: (() -> Void)?
    @ViewBuilder var trailing: () -> Trailing

    init(
        title: String,
        titleColor: Color = KelinColor.textPrimary,
        value: String? = nil,
        showsChevron: Bool = false,
        minHeight: CGFloat = KelinSize.settingsRowHeight,
        action: (() -> Void)? = nil,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.title = title
        self.titleColor = titleColor
        self.value = value
        self.showsChevron = showsChevron
        self.minHeight = minHeight
        self.action = action
        self.trailing = trailing
    }

    var body: some View {
        Group {
            if let action {
                Button(action: action) {
                    rowContent
                }
                .buttonStyle(.plain)
            } else {
                rowContent
            }
        }
    }

    private var rowContent: some View {
        HStack(spacing: 0) {
            Text(title)
                .kelinFont(KelinTypography.body)
                .fontWeight(titleColor == KelinColor.danger ? .medium : .regular)
                .foregroundStyle(titleColor)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 12)

            if let value {
                Text(value)
                    .kelinTypography(KelinTypography.body, color: KelinColor.textSecondary)
                    .lineLimit(1)
            }

            trailing()

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary.opacity(0.55))
                    .padding(.leading, value == nil ? 0 : 6)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, KelinSpacing.standard)
        .frame(minHeight: minHeight)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityValue(value ?? "")
    }
}

extension KelinListRow where Trailing == EmptyView {
    init(
        title: String,
        titleColor: Color = KelinColor.textPrimary,
        value: String? = nil,
        showsChevron: Bool = false,
        minHeight: CGFloat = KelinSize.settingsRowHeight,
        action: (() -> Void)? = nil
    ) {
        self.init(
            title: title,
            titleColor: titleColor,
            value: value,
            showsChevron: showsChevron,
            minHeight: minHeight,
            action: action,
            trailing: { EmptyView() }
        )
    }
}
