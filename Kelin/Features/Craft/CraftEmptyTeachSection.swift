import SwiftUI

/// 未传艺时的空态与「凝识受艺」 orb 入口（Stitch 传艺空态稿）。
struct CraftEmptyTeachSection: View {
    let spiritStageImageName: String
    let onTeach: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            emptyCard
            CraftTeachPrimaryButton(action: onTeach)
                .padding(.top, 20)
        }
    }

    private var emptyCard: some View {
        VStack(spacing: 0) {
            CraftOpenGrimoireIllustration(
                spiritStageImageName: spiritStageImageName,
                reduceMotion: reduceMotion
            )
            .padding(.top, 20)
            .padding(.bottom, 8)

            Text(String(localized: "还没教过它。把你会的一件事写下来。"))
                .kelinFont(KelinTypography.secondary)
                .foregroundStyle(KelinColor.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            HStack(spacing: 8) {
                Circle()
                    .fill(KelinColor.accent.opacity(0.7))
                    .frame(width: 6, height: 6)
                    .modifier(PulseOpacityModifier(enabled: !reduceMotion))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(KelinColor.surfaceSecondary.opacity(0.45))
            .clipShape(Capsule())
            .padding(.top, 12)
            .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous)
                .fill(KelinColor.surfacePrimary)
                .overlay(alignment: .topTrailing) {
                    Circle()
                        .fill(KelinColor.accent.opacity(0.08))
                        .frame(width: 120, height: 120)
                        .blur(radius: 20)
                        .offset(x: 28, y: -28)
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous)
                .stroke(KelinColor.borderSubtle, lineWidth: 1)
        }
    }
}

private struct CraftOpenGrimoireIllustration: View {
    let spiritStageImageName: String
    let reduceMotion: Bool

    var body: some View {
        ZStack {
            if !reduceMotion {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                KelinColor.accentCold.opacity(0.15),
                                KelinColor.accent.opacity(0.2),
                                .clear,
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 144, height: 144)
                    .blur(radius: 16)
                    .modifier(PulseOpacityModifier(enabled: true))

                Circle()
                    .stroke(KelinColor.accent.opacity(0.2), lineWidth: 1)
                    .frame(width: 128, height: 128)
                    .opacity(0.4)
                    .modifier(PulseScaleModifier(enabled: true))
            }

            CraftGrimoireBookDrawing()
                .frame(width: 144, height: 144)
                .offset(y: 10)

            CraftSpiritPortraitView(stageImageName: spiritStageImageName, diameter: 80)
                .offset(y: -34)

            Circle()
                .fill(KelinColor.accentCold)
                .frame(width: 6, height: 6)
                .shadow(color: KelinColor.accentCold, radius: 3)
                .offset(x: 36, y: -44)
                .modifier(PulseOpacityModifier(enabled: !reduceMotion))

            Circle()
                .fill(KelinColor.accent)
                .frame(width: 4, height: 4)
                .shadow(color: KelinColor.accent, radius: 2)
                .offset(x: -42, y: 18)
                .modifier(PulseOpacityModifier(enabled: !reduceMotion, delay: 1.2))
        }
        .frame(width: 144, height: 168)
    }
}

private struct PulseOpacityModifier: ViewModifier {
    let enabled: Bool
    var delay: Double = 0

    @State private var pulsing = false

    func body(content: Content) -> some View {
        content
            .opacity(enabled ? (pulsing ? 0.45 : 1) : 1)
            .animation(
                enabled ? .easeInOut(duration: 2).repeatForever(autoreverses: true).delay(delay) : nil,
                value: pulsing
            )
            .onAppear {
                guard enabled else { return }
                pulsing = true
            }
    }
}

private struct PulseScaleModifier: ViewModifier {
    let enabled: Bool

    @State private var pulsing = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(enabled && pulsing ? 1.08 : 1)
            .animation(
                enabled ? .easeInOut(duration: 5).repeatForever(autoreverses: true) : nil,
                value: pulsing
            )
            .onAppear {
                guard enabled else { return }
                pulsing = true
            }
    }
}

#Preview("未传艺空态") {
    ScrollView {
        CraftEmptyTeachSection(spiritStageImageName: "whelp_image", onTeach: {})
            .padding()
    }
    .background(KelinColor.backgroundBase)
}
