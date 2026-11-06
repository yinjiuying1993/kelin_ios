import SwiftUI

/// 房间精灵外形。阶段图片键对应三套 UI：
/// `whelp_image` 初期破壳，`formed_image` 中期悬浮，`awake_image` 成熟期完整身形。
struct RoomSpiritEntityView: View {
    let stageImageName: String
    let spiritName: String
    let canvasSize: CGSize
    var onTap: () -> Void
    var dialogueLine: String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovering = false

    var body: some View {
        let metrics = SpiritEntityMetrics.scaled(to: canvasSize)
        spiritEntity(metrics: metrics)
            .frame(width: metrics.width, height: metrics.height)
            .position(x: canvasSize.width * 0.5, y: canvasSize.height * 0.46)
            .onAppear(perform: startHover)
    }

    private func spiritEntity(metrics: SpiritEntityMetrics) -> some View {
        ZStack {
            if let dialogueLine {
                spiritDialogueBubble(dialogueLine)
                    .offset(y: -(metrics.height * 0.5 + 40))
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
            }

            Ellipse()
                .fill(Color.black.opacity(0.6))
                .blur(radius: 10)
                .frame(width: metrics.shadowWidth, height: metrics.shadowHeight)
                .scaleEffect(x: hovering ? 0.82 : 1, y: 1)
                .opacity(hovering ? 0.22 : 0.4)
                .offset(y: metrics.height * 0.42)

            Button(action: onTap) {
                spiritBody(metrics: metrics)
                    .offset(y: hovering ? -8 : 0)
                    .scaleEffect(hovering ? 1.02 : 1)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(RoomHotspotRules.accessibilityLabel(for: .spirit)) \(spiritName)")
            .accessibilityHint(RoomHotspotRules.accessibilityHint(for: .spirit))
        }
    }

    @ViewBuilder
    private func spiritBody(metrics: SpiritEntityMetrics) -> some View {
        switch stageImageName {
        case "formed_image":
            FormedSpiritBody(metrics: metrics)
        case "awake_image":
            AwakeSpiritBody(metrics: metrics)
        default:
            WhelpSpiritBody(metrics: metrics)
        }
    }

    private func spiritDialogueBubble(_ text: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(KelinColor.accent)
                .frame(width: 6, height: 6)
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.textPrimary)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, KelinSpacing.compact)
        .padding(.vertical, KelinSpacing.small)
        .background(KelinColor.surfacePrimary.opacity(0.95))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard))
        .overlay {
            RoundedRectangle(cornerRadius: KelinRadius.standard)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
    }

    private func startHover() {
        guard !reduceMotion else { return }
        withAnimation(.easeInOut(duration: 2.25).repeatForever(autoreverses: true)) {
            hovering = true
        }
    }
}

// MARK: - 初期：破壳雏形

/// 设计稿 280×280 原图，`screen` 叠加 + 径向遮罩融进房间背景。
private struct WhelpSpiritBody: View {
    let metrics: SpiritEntityMetrics

    var body: some View {
        let artSize = metrics.width * (280 / SpiritEntityMetrics.designWidth)
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            SpiritPalette.glow.opacity(0.45),
                            SpiritPalette.glow.opacity(0.15),
                            .clear,
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: artSize * 0.2
                    )
                )
                .frame(width: artSize * 0.4, height: artSize * 0.4)
                .blur(radius: 12)
                .opacity(0.25)

            Image("SpiritWhelp")
                .resizable()
                .scaledToFit()
                .frame(width: artSize, height: artSize)
                .saturation(1.05)
                .blendMode(.screen)
                .mask {
                    RadialGradient(
                        colors: [.black, .black, .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: artSize * 0.5
                    )
                }
                .accessibilityHidden(true)

            SpiritFragments()
                .offset(y: -artSize * 0.04)
        }
        .frame(width: metrics.width, height: metrics.height)
    }
}

// MARK: - 中期：悬浮灵体

/// 设计稿 300×300 透明原图。深色身体不能用 `screen`，否则会被背景吃掉。
private struct FormedSpiritBody: View {
    let metrics: SpiritEntityMetrics

    var body: some View {
        let artSize = metrics.width * (300 / SpiritEntityMetrics.designWidth)
        ZStack {
            Image("SpiritFormed")
                .resizable()
                .scaledToFit()
                .frame(width: artSize, height: artSize)
                .accessibilityHidden(true)

            SpiritFragments()
        }
        .frame(width: metrics.width, height: metrics.height)
    }
}

// MARK: - 成熟期：完整身形

/// 设计稿 330×330，`screen` 叠加深色背景，径向遮罩从 52% 淡出到 72%。
private struct AwakeSpiritBody: View {
    let metrics: SpiritEntityMetrics

    var body: some View {
        let artSize = metrics.width * (330 / SpiritEntityMetrics.designWidth)
        ZStack {
            Image("SpiritAwake")
                .resizable()
                .scaledToFit()
                .frame(width: artSize, height: artSize)
                .blendMode(.screen)
                .mask {
                    RadialGradient(
                        stops: [
                            .init(color: .black, location: 0.52),
                            .init(color: .clear, location: 0.72),
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: artSize * 0.7071
                    )
                }
                .accessibilityHidden(true)

            SpiritFragments()
        }
        .frame(width: metrics.width, height: metrics.height)
    }
}

private struct SpiritFragments: View {
    var body: some View {
        ZStack {
            fragment.offset(x: -52, y: -36)
            fragment.offset(x: 58, y: -18)
            fragment.offset(x: 46, y: 42)
        }
        .allowsHitTesting(false)
    }

    private var fragment: some View {
        RoundedRectangle(cornerRadius: 1.5, style: .continuous)
            .fill(Color.white.opacity(0.55))
            .frame(width: 5, height: 5)
            .shadow(color: SpiritPalette.glow.opacity(0.8), radius: 3)
    }
}

private enum SpiritPalette {
    static let glow = Color(hex: 0x8C7CFF)
}

private struct SpiritEntityMetrics {
    static let designWidth: CGFloat = 184
    static let designHeight: CGFloat = 224
    static let designCanvasWidth: CGFloat = 390

    let width: CGFloat
    let height: CGFloat
    let coreWidth: CGFloat
    let coreHeight: CGFloat
    let shadowWidth: CGFloat
    let shadowHeight: CGFloat
    let eyeSize: CGFloat

    static func scaled(to canvasSize: CGSize) -> SpiritEntityMetrics {
        let scale = min(1, canvasSize.width / (designCanvasWidth - KelinSpacing.pageHorizontal * 2))
        return SpiritEntityMetrics(
            width: designWidth * scale,
            height: designHeight * scale,
            coreWidth: 80 * scale,
            coreHeight: 112 * scale,
            shadowWidth: 112 * scale,
            shadowHeight: 20 * scale,
            eyeSize: 8
        )
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
