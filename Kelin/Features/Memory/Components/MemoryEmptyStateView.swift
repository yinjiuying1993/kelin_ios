import SwiftUI

struct MemoryEmptyStateView: View {
    let spiritName: String
    let onTalk: () -> Void

    var body: some View {
        KelinEmptyState(
            systemImage: "square.stack.3d.up",
            title: String(localized: "还没有刻痕"),
            message: String(localized: "与\(spiritName)日常对话后，会逐渐在身上留下相处的记忆与痕迹。"),
            actionTitle: String(localized: "去说一句话"),
            actionSystemImage: "bubble.left.fill",
            action: onTalk
        )
    }
}
