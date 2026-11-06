import SwiftUI

/// 传艺首页主按钮。外观直接使用 `CraftTeachButton` 切图。
struct CraftTeachPrimaryButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image("CraftTeachButton")
                .resizable()
                .scaledToFit()
                .containerRelativeFrame(.horizontal) { width, _ in width / 2 }
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
        }
        .buttonStyle(CraftTeachImageButtonStyle())
        .accessibilityLabel(String(localized: "传艺"))
        .accessibilityHint(String(localized: "教一项本事"))
    }
}

private struct CraftTeachImageButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

#Preview("传艺主按钮") {
    CraftTeachPrimaryButton(action: {})
        .padding(.horizontal, 20)
        .padding()
        .background(KelinColor.backgroundBase)
}
