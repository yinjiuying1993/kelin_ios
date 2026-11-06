import SwiftUI

struct ChatSpiritSpeechBar: View {
    let durationMs: Int
    let isPlaying: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(KelinColor.accent)
                    .frame(width: 20, height: 20)

                HStack(alignment: .center, spacing: 3) {
                    ForEach(0..<ChatLayout.speechBarWaveCount, id: \.self) { index in
                        Capsule()
                            .fill(KelinColor.accent.opacity(isPlaying ? 0.95 : 0.45))
                            .frame(width: ChatLayout.speechBarWaveWidth, height: waveHeight(index))
                    }
                }

                Text(VoiceRules.formattedPlaybackDuration(milliseconds: durationMs))
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundStyle(KelinColor.textPrimary)
            }
            .padding(.horizontal, 12)
            .frame(minWidth: ChatLayout.speechBarMinWidth, alignment: .leading)
            .frame(height: ChatLayout.speechBarHeight)
            .background(KelinColor.surfaceSecondary.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous)
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .frame(minHeight: KelinSize.minimumTouchTarget, alignment: .leading)
        .accessibilityLabel(
            isPlaying
                ? String(localized: "停止播放")
                : String(localized: "播放回复 \(VoiceRules.formattedPlaybackDuration(milliseconds: durationMs))")
        )
    }

    private func waveHeight(_ index: Int) -> CGFloat {
        let pattern: [CGFloat] = [8, 14, 20, 12, 9]
        let base = pattern[index % pattern.count]
        return isPlaying ? base : max(base - 4, 6)
    }
}
