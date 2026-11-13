import SwiftUI

/// 冷启动和状态查询用同一张版式。标记尺寸、位置与 `LaunchScreen.storyboard` 一致，避免交接时闪一下。
struct LaunchGateView: View {
    /// 与启动图 `LaunchMark` 的点尺寸相同。
    private static let markSide: CGFloat = 280
    /// 与启动图 `centerY` 常量相同。
    private static let markCenterOffset: CGFloat = -60

    let phase: AppPhase
    let onRetry: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var haloVisible = false

    var body: some View {
        GeometryReader { geo in
            let markCenterY = geo.size.height / 2 + Self.markCenterOffset
            ZStack {
                KelinColor.backgroundBase
                RadialGradient(
                    colors: [
                        KelinColor.backgroundCenter,
                        KelinColor.backgroundBase,
                        KelinColor.backgroundEdge,
                    ],
                    center: UnitPoint(x: 0.5, y: 0.38),
                    startRadius: 0,
                    endRadius: 520
                )

                ambientParticles
                    .allowsHitTesting(false)

                spiritMark
                    .position(x: geo.size.width / 2, y: markCenterY)

                brandCopy
                    .position(
                        x: geo.size.width / 2,
                        y: markCenterY + Self.markSide / 2 + KelinSpacing.largeSection + 33.5
                    )

                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    footer
                        .padding(.bottom, geo.safeAreaInsets.bottom + KelinSpacing.standard)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .onAppear(perform: startBreathing)
    }

    private var brandCopy: some View {
        VStack(spacing: KelinSpacing.compact) {
            Text(String(localized: "寄灵"))
                .kelinTypography(KelinTypography.largeTitle)
                .tracking(2.2)

            Text(String(localized: "相处，会在身上留下痕迹"))
                .kelinTypography(KelinTypography.body, color: KelinColor.textSecondary)
                .tracking(0.6)
                .opacity(0.9)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, KelinSpacing.pageHorizontal)
    }

    private var spiritMark: some View {
        ZStack {
            Circle()
                .fill(KelinColor.accent.opacity(haloVisible ? 0.18 : 0.08))
                .frame(width: 240, height: 240)
                .blur(radius: 40)

            Circle()
                .fill(KelinColor.primaryTint.opacity(haloVisible ? 0.28 : 0.14))
                .frame(width: 176, height: 176)
                .blur(radius: 24)

            Image("LaunchMark")
                .resizable()
                .scaledToFit()
                .frame(width: Self.markSide, height: Self.markSide)
                .accessibilityHidden(true)

            LaunchParticle(color: KelinColor.primaryTint, diameter: 3, duration: 1.9, delay: 0.2)
                .offset(x: 86, y: -118)

            LaunchParticle(color: KelinColor.accentCold, diameter: 2, duration: 1.2, delay: 0.4)
                .offset(x: -78, y: 94)
        }
        .frame(width: Self.markSide, height: Self.markSide)
        .accessibilityHidden(true)
    }

    private var footer: some View {
        VStack(spacing: KelinSpacing.section) {
            if case let .recoverableError(error) = phase {
                KelinStatusCard(
                    state: .failure(ErrorCopy.app(error)),
                    recoveryAction: onRetry
                )
                .padding(.horizontal, KelinSpacing.pageHorizontal)
            } else {
                loadingDots
                    .accessibilityLabel(String(localized: "正在加载"))
            }

            Text(String(localized: "心智伴生 · 独特灵体"))
                .kelinTypography(KelinTypography.label, color: KelinColor.textSecondary.opacity(0.7))
                .tracking(1.9)
        }
    }

    private var loadingDots: some View {
        HStack(spacing: 10) {
            LaunchParticle(color: KelinColor.accent, diameter: 6, duration: 0.8, delay: 0)
            LaunchParticle(color: KelinColor.accent, diameter: 6, duration: 0.8, delay: 0.35)
            LaunchParticle(color: KelinColor.accent, diameter: 6, duration: 0.8, delay: 0.7)
        }
        .shadow(color: KelinColor.accent.opacity(0.8), radius: 4)
        .accessibilityElement(children: .ignore)
    }

    private var ambientParticles: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            ZStack {
                particle(KelinColor.primaryTint, 2, 2.0, 0, at: CGPoint(x: width * 0.22, y: height * 0.18))
                particle(KelinColor.accent, 1.5, 2.75, 1.2, at: CGPoint(x: width * 0.81, y: height * 0.32))
                particle(KelinColor.accentCold, 2, 3.0, 2.1, at: CGPoint(x: width * 0.14, y: height * 0.58))
                particle(KelinColor.primaryTint, 1.5, 2.4, 0.8, at: CGPoint(x: width * 0.75, y: height * 0.68))
                particle(KelinColor.primaryTint, 1, 1.75, 2.6, at: CGPoint(x: width * 0.68, y: height * 0.42))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func particle(
        _ color: Color,
        _ diameter: CGFloat,
        _ duration: Double,
        _ delay: Double,
        at point: CGPoint
    ) -> some View {
        LaunchParticle(color: color, diameter: diameter, duration: duration, delay: delay)
            .position(point)
    }

    private func startBreathing() {
        guard !reduceMotion else {
            haloVisible = true
            return
        }
        withAnimation(.easeInOut(duration: 2.1).repeatForever(autoreverses: true)) {
            haloVisible = true
        }
    }
}

private struct LaunchParticle: View {
    let color: Color
    let diameter: CGFloat
    let duration: Double
    let delay: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dimmed = false

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: diameter, height: diameter)
            .opacity(reduceMotion ? 0.7 : (dimmed ? 0.35 : 1))
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(
                    .easeInOut(duration: duration)
                        .repeatForever(autoreverses: true)
                        .delay(delay)
                ) {
                    dimmed = true
                }
            }
    }
}

#Preview("启动") {
    LaunchGateView(phase: .restoringSession, onRetry: {})
}

#Preview("可恢复错误") {
    LaunchGateView(
        phase: .recoverableError(.networkUnavailable),
        onRetry: {}
    )
}
