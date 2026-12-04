import SwiftUI
import UIKit

enum KelinKeyboard {
    static func dismiss() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }
}

extension View {
    /// 点击空白收起键盘；用 simultaneousGesture，不抢按钮点击。
    func kelinDismissKeyboardOnTap() -> some View {
        simultaneousGesture(
            TapGesture().onEnded { _ in
                KelinKeyboard.dismiss()
            }
        )
    }

    /// 页面径向渐变背景：中心 `#171B28` → 边缘 `#0E1118`，底色 `#10131B`。
    func kelinScreenBackground() -> some View {
        modifier(KelinScreenBackgroundModifier())
    }

    /// 仅应用字号/行高，颜色仍由后续 `foregroundStyle` 或环境继承。
    func kelinFont(_ style: KelinTypography.Style) -> some View {
        font(style.font)
            .lineSpacing(style.lineSpacing)
    }

    func kelinTypography(_ style: KelinTypography.Style, color: Color = KelinColor.textPrimary) -> some View {
        kelinFont(style)
            .foregroundStyle(color)
    }

    func kelinStandardCard() -> some View {
        padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary.opacity(0.96))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard))
        .overlay {
            RoundedRectangle(cornerRadius: KelinRadius.standard)
                .stroke(KelinColor.borderSubtle, lineWidth: 1)
        }
    }

    /// 430 pt 及以上屏幕居中限宽，避免卡片和操作坞被无限拉宽。
    func kelinConstrainedContentWidth() -> some View {
        modifier(KelinConstrainedContentWidthModifier())
    }
}

private struct KelinConstrainedContentWidthModifier: ViewModifier {
    func body(content: Content) -> some View {
        GeometryReader { geometry in
            content
                .frame(
                    maxWidth: min(geometry.size.width, KelinLayout.referenceCanvasWidth + 24),
                    maxHeight: .infinity
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct KelinScreenBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                KelinColor.backgroundBase
                    .ignoresSafeArea()
                    .overlay {
                        RadialGradient(
                            colors: [
                                KelinColor.backgroundCenter,
                                KelinColor.backgroundEdge,
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: 420
                        )
                        .ignoresSafeArea()
                    }
            }
    }
}
