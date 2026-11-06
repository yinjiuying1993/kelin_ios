import SwiftUI

struct AskMatchingView: View {
    let context: AskMatchingContext
    var isRunning: Bool = true
    var errorMessage: String?
    var onRetry: (() -> Void)?
    let onBack: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var fluxIndex = 0
    @State private var fluxVisible = true
    @State private var orbitAngle: Angle = .zero
    @State private var innerOrbitAngle: Angle = .zero
    @State private var shimmerPhase: CGFloat = -1

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: KelinSpacing.section) {
                    questionCard
                    if let errorMessage {
                        errorBanner(errorMessage)
                    }
                    matchingStage
                    principleCard
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, KelinSpacing.standard)
                .padding(.bottom, KelinSpacing.standard)
            }
            .scrollIndicators(.hidden)

            footer
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, 8)
                .padding(.bottom, KelinSpacing.standard)
                .background(KelinColor.backgroundBase)
        }
        .background(KelinColor.backgroundBase)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .onAppear {
            startAnimations()
        }
        .onDisappear {
            fluxTask?.cancel()
        }
    }

    @State private var fluxTask: Task<Void, Never>?

    private func errorBanner(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(message)
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.accentWarm)
            if let onRetry {
                Button(String(localized: "重试")) {
                    onRetry()
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(KelinColor.accent)
            }
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfaceSecondary.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
    }

    private var header: some View {
        ZStack {
            Text(String(localized: "寻访中"))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
                .accessibilityAddTraits(.isHeader)

            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(KelinColor.textSecondary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "返回"))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: 56)
        .background(KelinColor.backgroundBase.opacity(0.92))
    }

    private var questionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    PulsingDot()
                    Text(String(localized: "问艺寻访"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.primaryTint)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(KelinColor.accentSurface)
                .clipShape(Capsule())

                Spacer(minLength: 8)
                Text(String(localized: "方才提问"))
                    .font(.system(size: 13))
                    .foregroundStyle(KelinColor.textSecondary)
            }

            Text(context.question)
                .font(.system(size: 15))
                .foregroundStyle(KelinColor.textPrimary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var matchingStage: some View {
        VStack(spacing: KelinSpacing.section) {
            ZStack {
                Circle()
                    .fill(KelinColor.accent.opacity(0.12))
                    .frame(width: 190, height: 190)
                    .blur(radius: 24)
                    .opacity(reduceMotion ? 0.6 : 1)

                orbitRings

                ZStack {
                    Circle()
                        .fill(KelinColor.surfaceSecondary)
                        .frame(width: 112, height: 112)
                        .overlay {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            KelinColor.accent.opacity(0.2),
                                            Color.clear,
                                            KelinColor.accentSurface.opacity(0.4),
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                        }

                    VStack(spacing: 4) {
                        Circle()
                            .fill(KelinColor.accentSurface.opacity(0.8))
                            .frame(width: 40, height: 40)
                            .overlay {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 22, weight: .medium))
                                    .foregroundStyle(KelinColor.primaryTint)
                            }
                            .shadow(color: KelinColor.accent.opacity(0.45), radius: 12)
                        Text(String(localized: "感应中"))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                            .tracking(2)
                    }
                }
            }
            .frame(height: 210)

            VStack(spacing: 10) {
                Text(String(localized: "匹配中 · 正在找有这门本事的精灵"))
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
                    .multilineTextAlignment(.center)

                VStack(spacing: 4) {
                    Text(String(localized: "一次只寻访一只 · 绝不嘈杂打扰"))
                        .font(.system(size: 13))
                        .foregroundStyle(KelinColor.textSecondary)
                        .multilineTextAlignment(.center)
                    Text(context.fluxLines[fluxIndex])
                        .font(.system(size: 13))
                        .foregroundStyle(KelinColor.primaryTint.opacity(fluxVisible ? 0.9 : 0))
                        .multilineTextAlignment(.center)
                        .animation(.easeInOut(duration: 0.35), value: fluxVisible)
                }
                .frame(maxWidth: 300)

                HStack(spacing: 8) {
                    ForEach(0..<3, id: \.self) { index in
                        Circle()
                            .fill(KelinColor.accent)
                            .frame(width: 6, height: 6)
                            .opacity(reduceMotion ? 1 : 0.35)
                            .animation(
                                reduceMotion
                                    ? nil
                                    : .easeInOut(duration: 0.8).repeatForever().delay(Double(index) * 0.3),
                                value: reduceMotion
                            )
                    }
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 8)
        }
        .padding(.vertical, 8)
    }

    private var orbitRings: some View {
        ZStack {
            Circle()
                .stroke(KelinColor.accent.opacity(0.12), style: StrokeStyle(lineWidth: 1, dash: [3, 4]))
                .frame(width: 164, height: 164)
            Circle()
                .stroke(KelinColor.accent.opacity(0.18), lineWidth: 1)
                .frame(width: 124, height: 124)

            OrbitDots(angle: orbitAngle, radius: 82, dots: [
                (KelinColor.primaryTint, 2),
                (KelinColor.primaryTint.opacity(0.5), 1.5),
                (KelinColor.accent.opacity(0.6), 1.5),
            ])
            OrbitDots(angle: innerOrbitAngle, radius: 62, dots: [
                (KelinColor.primaryTint.opacity(0.9), 2.5),
                (KelinColor.accentCold.opacity(0.7), 1.5),
                (KelinColor.accentWarm.opacity(0.7), 2),
            ])
        }
        .frame(width: 190, height: 190)
    }

    private var principleCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "leaf")
                    .font(.system(size: 16))
                    .foregroundStyle(KelinColor.textSecondary)
                Text(String(localized: "寻访心契"))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
            }
            bullet(String(localized: "若无匹配技能的精灵，系统将如实告知接不住，不作敷衍勉强。"))
            bullet(String(localized: "匹配成功后，它将即刻接引并在静谧长夜为你解答。"))
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var footer: some View {
        VStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous)
                    .fill(KelinColor.accentSurface)
                if !reduceMotion {
                    LinearGradient(
                        colors: [
                            Color.clear,
                            KelinColor.accent.opacity(0.25),
                            Color.clear,
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .offset(x: shimmerPhase * 320)
                    .mask {
                        RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous)
                    }
                }
                Text(isRunning ? String(localized: "寻访中…") : String(localized: "处理中…"))
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(KelinColor.textPrimary.opacity(0.7))
            }
            .frame(height: KelinSize.primaryButtonHeight)
            .accessibilityLabel(String(localized: "寻访中"))

            Text(String(localized: "匹配和作答完成前，问题不可修改"))
                .font(.system(size: 12))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.6))
                .multilineTextAlignment(.center)
        }
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(KelinColor.textSecondary.opacity(0.5))
                .frame(width: 4, height: 4)
                .padding(.top, 6)
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func startAnimations() {
        guard !reduceMotion else { return }

        withAnimation(.linear(duration: 32).repeatForever(autoreverses: false)) {
            orbitAngle = .degrees(360)
        }
        withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
            innerOrbitAngle = .degrees(-360)
        }
        withAnimation(.linear(duration: 2.4).repeatForever(autoreverses: false)) {
            shimmerPhase = 1.2
        }

        fluxTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3.2))
                await MainActor.run {
                    fluxVisible = false
                }
                try? await Task.sleep(for: .milliseconds(350))
                await MainActor.run {
                    fluxIndex = (fluxIndex + 1) % context.fluxLines.count
                    fluxVisible = true
                }
            }
        }
    }
}

private struct PulsingDot: View {
    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .fill(KelinColor.accent.opacity(0.75))
                .frame(width: 6, height: 6)
                .scaleEffect(pulse ? 1.8 : 1)
                .opacity(pulse ? 0 : 0.75)
            Circle()
                .fill(KelinColor.accent)
                .frame(width: 6, height: 6)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.2).repeatForever(autoreverses: false)) {
                pulse = true
            }
        }
    }
}

private struct OrbitDots: View {
    let angle: Angle
    let radius: CGFloat
    let dots: [(Color, CGFloat)]

    var body: some View {
        ZStack {
            ForEach(Array(dots.enumerated()), id: \.offset) { index, dot in
                let fraction = Double(index) / Double(max(dots.count, 1))
                Circle()
                    .fill(dot.0)
                    .frame(width: dot.1 * 2, height: dot.1 * 2)
                    .offset(y: -radius)
                    .rotationEffect(.degrees(fraction * 360) + angle)
            }
        }
    }
}

#Preview("寻访中") {
    AskMatchingView(
        context: .sample(question: "今天下暴雨，路灯的光晕在积水里全散开了…"),
        onBack: {}
    )
}
