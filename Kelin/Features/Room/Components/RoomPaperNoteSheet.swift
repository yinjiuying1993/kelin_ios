import SwiftUI

struct RoomPaperNoteSheet: View {
    let letter: RoomLetter
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: KelinSpacing.standard) {
            header
            Text(letter.displayTitle)
                .kelinTypography(KelinTypography.body)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(KelinSpacing.compact)
                .background(KelinColor.surfaceSecondary.opacity(0.6))
                .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small))
            footer
        }
        .padding(KelinSpacing.pageHorizontal)
        .kelinScreenBackground()
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var header: some View {
        HStack(alignment: .top) {
            Text(String(localized: "字条"))
                .kelinTypography(KelinTypography.cardTitle)
            Spacer()
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .foregroundStyle(KelinColor.textSecondary)
                    .frame(
                        width: RoomHotspotRules.minimumTouchTarget,
                        height: RoomHotspotRules.minimumTouchTarget
                    )
                    .background(KelinColor.surfaceSecondary)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "关闭"))
        }
    }

    private var footer: some View {
        HStack {
            Spacer()
            Button(action: onDismiss) {
                Text(String(localized: "收起折好"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.accent)
                    .padding(.horizontal, KelinSpacing.standard)
                    .frame(minHeight: RoomHotspotRules.minimumTouchTarget)
                    .background(KelinColor.accentSurface)
                    .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small))
            }
            .buttonStyle(.plain)
        }
    }
}
