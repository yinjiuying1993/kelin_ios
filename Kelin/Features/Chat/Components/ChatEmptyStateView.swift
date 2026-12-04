import SwiftUI

struct ChatEmptyStateView: View {
    var body: some View {
        KelinEmptyState(
            systemImage: "ellipsis.message",
            iconStyle: .plain,
            title: String(localized: "还没有对话"),
            message: String(localized: "想说的话，从这里开始。")
        )
        .padding(.vertical, KelinSpacing.largeSection)
        .accessibilityElement(children: .combine)
    }
}
