import SwiftUI

struct AskView: View {
    let board: AskBoard
    var isLoading: Bool = false
    var loadErrorMessage: String?
    var onRetry: (() -> Void)?
    let onRoom: () -> Void
    let onCraft: () -> Void
    let onReview: (AskRecord) -> Void
    let onAll: () -> Void
    let onOpenDetail: (AskRecord) -> Void
    let onOpenSpirit: (AskRecord) -> Void
    let onAsk: () -> Void
    var onMessages: () -> Void = {}

    var body: some View {
        ZStack {
            KelinColor.backgroundBase
                .ignoresSafeArea()

            VStack(spacing: 0) {
                title
                ScrollView {
                    VStack(alignment: .leading, spacing: KelinSpacing.section) {
                        if let loadErrorMessage {
                            loadErrorBanner(loadErrorMessage)
                        }
                        recentSection
                        secondarySection
                    }
                    .padding(.horizontal, KelinSpacing.pageHorizontal)
                    .padding(.top, 8)
                    .padding(.bottom, KelinSpacing.section)
                }
                .scrollIndicators(.hidden)
                .scrollContentBackground(.hidden)
                tabBar
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private var title: some View {
        ZStack {
            Text(String(localized: "问艺"))
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
                .accessibilityAddTraits(.isHeader)

            HStack {
                Color.clear
                    .frame(width: 44, height: 44)
                Spacer(minLength: 0)
                Button(action: onAll) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "全部问答"))
            }
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: 56)
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !board.recent.isEmpty || isLoading {
                HStack {
                    Text(String(localized: "最近提问"))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                    Spacer(minLength: 8)
                    Text(String(localized: "近 \(board.recent.count) 条沉思记录"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary)
                }
                .padding(.horizontal, 4)
            }

            VStack(spacing: 12) {
                if isLoading, board.recent.isEmpty {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else if board.recent.isEmpty {
                    AskEmptyOrbitState()
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                        .padding(.bottom, 4)
                } else {
                    ForEach(board.recent) { record in
                        questionCard(record)
                    }
                }
            }
        }
    }

    private func loadErrorBanner(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(message)
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.accentWarm)
            if let onRetry {
                Button(String(localized: "重试"), action: onRetry)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(KelinColor.accent)
            }
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfaceSecondary.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
    }

    private func questionCard(_ record: AskRecord) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(toneColor(record.tone))
                        .frame(width: 8, height: 8)
                        .shadow(color: toneColor(record.tone).opacity(0.6), radius: 4)
                    if record.spiritID != nil {
                        Button {
                            onOpenSpirit(record)
                        } label: {
                            HStack(spacing: 4) {
                                Text(record.answerer)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(toneColor(record.tone))
                                    .lineLimit(1)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(toneColor(record.tone))
                                    .fixedSize()
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(record.answerer)
                        .accessibilityHint(String(localized: "精灵详情"))
                    } else {
                        Text(record.answerer)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(toneColor(record.tone))
                            .lineLimit(1)
                    }
                    Text(record.rankTitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(rankForeground(record.tone))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(rankBackground(record.tone))
                        .clipShape(Capsule())
                        .fixedSize()
                }
                Spacer(minLength: 8)
                Button {
                    onOpenDetail(record)
                } label: {
                    HStack(spacing: 2) {
                        if !record.askedAt.isEmpty && record.askedAt != "—" {
                            Text(record.askedAt)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(KelinColor.textSecondary)
                                .fixedSize()
                        }
                        AskQuestionLinkIcon(sparkle: toneColor(record.tone))
                            .frame(width: 32, height: 32)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "问艺详情"))
            }

            Button {
                onOpenDetail(record)
            } label: {
                Text(record.question)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(KelinColor.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            HStack {
                if !record.skillTitle.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: "book.closed")
                            .font(.system(size: 13))
                            .foregroundStyle(KelinColor.textSecondary)
                        Text(record.skillTitle)
                            .font(.system(size: 13))
                            .foregroundStyle(KelinColor.textSecondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                reviewControl(record)
            }
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    @ViewBuilder
    private func reviewControl(_ record: AskRecord) -> some View {
        switch record.review {
        case .pending:
            HStack(spacing: 8) {
                Text(String(localized: "待评价"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(KelinColor.surfaceSecondary)
                    .clipShape(Capsule())
                Button {
                    onReview(record)
                } label: {
                    HStack(spacing: 4) {
                        Text(String(localized: "去评价"))
                            .font(.system(size: 12, weight: .medium))
                        Image(systemName: "arrow.forward")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(KelinColor.textPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(KelinColor.accent)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        case let .pleased(label):
            let color = label == "满意" ? KelinColor.success : AskColor.amber
            Text("😊 \(label)")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(color)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(color.opacity(0.10))
                .overlay {
                    Capsule()
                        .stroke(color.opacity(0.20), lineWidth: 1)
                }
                .clipShape(Capsule())
        }
    }

    private var secondarySection: some View {
        VStack(spacing: 12) {
            VStack(spacing: 8) {
                Button(action: onAsk) {
                    Image("AskActionButton")
                        .resizable()
                        .scaledToFit()
                        .containerRelativeFrame(.horizontal) { width, _ in width / 2 }
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
                .buttonStyle(AskImageButtonStyle())
                .accessibilityLabel(String(localized: "问艺"))
                .accessibilityHint(String(localized: "去提问"))

                Text(String(localized: "把心中的困惑，交由通晓本事的精灵接应"))
                    .font(.system(size: 13))
                    .foregroundStyle(KelinColor.textSecondary.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
            .padding(.top, 4)
        }
    }

    private var tabBar: some View {
        RoomDockView(
            primaryAction: .chat,
            selection: .ask,
            chrome: .tabBar,
            onPrimary: onRoom,
            onCraft: onCraft,
            onAsk: {},
            onMessages: onMessages
        )
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .padding(.bottom, KelinSpacing.standard)
    }

    private func toneColor(_ tone: AskAnswererTone) -> Color {
        switch tone {
        case .accent:
            KelinColor.accent
        case .warm:
            AskColor.amber
        case .cold:
            KelinColor.accentCold
        }
    }

    private func rankForeground(_ tone: AskAnswererTone) -> Color {
        tone == .accent ? KelinColor.primaryTint : KelinColor.textSecondary
    }

    private func rankBackground(_ tone: AskAnswererTone) -> Color {
        tone == .accent ? KelinColor.accentSurface : KelinColor.surfaceSecondary
    }
}

private enum AskColor {
    static let amber = Color(red: 255 / 255, green: 186 / 255, blue: 73 / 255)
}

/// 问艺记录右侧「查看提问详情」图标：文档、箭头，右上角一点高光。
private struct AskQuestionLinkIcon: View {
    var sparkle: Color

    var body: some View {
        Canvas { context, size in
            let scale = size.width / 24
            var ctx = context
            ctx.scaleBy(x: scale, y: scale)

            var mark = Path()
            mark.move(to: CGPoint(x: 8, y: 4.5))
            mark.addLine(to: CGPoint(x: 5, y: 4.5))
            mark.addArc(
                center: CGPoint(x: 5, y: 6.5),
                radius: 2,
                startAngle: .degrees(-90),
                endAngle: .degrees(180),
                clockwise: true
            )
            mark.addLine(to: CGPoint(x: 3, y: 17.5))
            mark.addArc(
                center: CGPoint(x: 5, y: 17.5),
                radius: 2,
                startAngle: .degrees(180),
                endAngle: .degrees(90),
                clockwise: true
            )
            mark.addLine(to: CGPoint(x: 19, y: 19.5))
            mark.addArc(
                center: CGPoint(x: 19, y: 17.5),
                radius: 2,
                startAngle: .degrees(90),
                endAngle: .degrees(0),
                clockwise: true
            )
            mark.addLine(to: CGPoint(x: 21, y: 11.5))
            mark.move(to: CGPoint(x: 10, y: 4.5))
            mark.addLine(to: CGPoint(x: 13.5, y: 8))
            mark.addLine(to: CGPoint(x: 10, y: 11.5))
            mark.move(to: CGPoint(x: 13.5, y: 8))
            mark.addLine(to: CGPoint(x: 3, y: 8))

            ctx.stroke(
                mark,
                with: .color(KelinColor.textSecondary),
                style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round)
            )
            ctx.fill(
                Path(ellipseIn: CGRect(x: 16, y: 4, width: 4, height: 4)),
                with: .color(sparkle.opacity(0.8))
            )

            var gleam = Path()
            gleam.move(to: CGPoint(x: 18, y: 2.5))
            gleam.addLine(to: CGPoint(x: 18, y: 4.5))
            gleam.move(to: CGPoint(x: 18, y: 7.5))
            gleam.addLine(to: CGPoint(x: 18, y: 9.5))
            gleam.move(to: CGPoint(x: 14.5, y: 6))
            gleam.addLine(to: CGPoint(x: 16.5, y: 6))
            gleam.move(to: CGPoint(x: 19.5, y: 6))
            gleam.addLine(to: CGPoint(x: 21.5, y: 6))
            ctx.stroke(
                gleam,
                with: .color(KelinColor.textSecondary),
                style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round)
            )
        }
        .frame(width: 18, height: 18)
        .accessibilityHidden(true)
    }
}

/// 未提问空态：外圈顺时针 40s，内圈逆时针 28s，中心罗盘与呼吸光晕。
private struct AskEmptyOrbitState: View {
    var body: some View {
        VStack(spacing: 8) {
            AskEmptyOrbit()
            Text(String(localized: "还没有提问"))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
                .padding(.top, 16)
            Text(String(localized: "还没问过。点提问，去找有这门本事的精灵。"))
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 280)
        }
    }
}

private struct AskEmptyOrbit: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var spinOuter = false
    @State private var spinInner = false
    @State private var glowDim = false
    @State private var ping = false

    var body: some View {
        ZStack {
            Circle()
                .fill(KelinColor.accent.opacity(0.15))
                .frame(width: 144, height: 144)
                .blur(radius: 24)
                .opacity(glowDim ? 0.45 : 1)

            orbitRing(
                diameter: 164,
                color: KelinColor.accent.opacity(0.25),
                dash: [4, 8]
            )
            .overlay {
                orbitDot(color: KelinColor.accent.opacity(0.8), diameter: 4)
                    .offset(y: -82)
                orbitDot(color: KelinColor.accentCold.opacity(0.6), diameter: 3)
                    .offset(y: 82)
            }
            .rotationEffect(.degrees(spinOuter ? 360 : 0))

            orbitRing(
                diameter: 132,
                color: KelinColor.accentCold.opacity(0.2),
                dash: [2, 12]
            )
            .overlay {
                orbitDot(color: KelinColor.accent.opacity(0.7), diameter: 4)
                    .offset(x: 66)
                orbitDot(color: KelinColor.accentWarm.opacity(0.7), diameter: 4)
                    .offset(x: -66)
            }
            .rotationEffect(.degrees(spinInner ? -360 : 0))

            ZStack {
                Circle()
                    .fill(KelinColor.surfacePrimary)
                    .frame(width: 96, height: 96)
                    .shadow(color: Color.black.opacity(0.7), radius: 16, y: 12)
                Circle()
                    .fill(KelinColor.accentSurface)
                    .frame(width: 64, height: 64)
                    .shadow(color: KelinColor.accent.opacity(0.25), radius: 6, y: -1)
                Image(systemName: "safari.fill")
                    .font(.system(size: 28, weight: .regular))
                    .foregroundStyle(KelinColor.accent)
                    .shadow(color: KelinColor.accent.opacity(0.65), radius: 8)
                orbitDot(color: KelinColor.accentCold, diameter: 8)
                    .shadow(color: KelinColor.accentCold, radius: 4)
                    .scaleEffect(ping ? 1.7 : 1)
                    .opacity(ping ? 0.15 : 0.6)
                    .offset(x: 28, y: -40)
                orbitDot(color: KelinColor.accentWarm.opacity(0.75), diameter: 6)
                    .shadow(color: KelinColor.accentWarm, radius: 3)
                    .offset(x: -42, y: 34)
            }
        }
        .frame(width: 176, height: 176)
        .accessibilityHidden(true)
        .onAppear(perform: startMotion)
    }

    private func orbitRing(diameter: CGFloat, color: Color, dash: [CGFloat]) -> some View {
        Circle()
            .stroke(color, style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: dash))
            .frame(width: diameter, height: diameter)
    }

    private func orbitDot(color: Color, diameter: CGFloat) -> some View {
        Circle()
            .fill(color)
            .frame(width: diameter, height: diameter)
    }

    private func startMotion() {
        guard !reduceMotion else { return }
        withAnimation(.linear(duration: 40).repeatForever(autoreverses: false)) {
            spinOuter = true
        }
        withAnimation(.linear(duration: 28).repeatForever(autoreverses: false)) {
            spinInner = true
        }
        withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
            glowDim = true
        }
        withAnimation(.easeOut(duration: 1.6).repeatForever(autoreverses: false)) {
            ping = true
        }
    }
}

private struct AskImageButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

#Preview("问艺") {
    NavigationStack {
        AskView(
            board: .sample,
            onRoom: {},
            onCraft: {},
            onReview: { _ in },
            onAll: {},
            onOpenDetail: { _ in },
            onOpenSpirit: { _ in },
            onAsk: {}
        )
    }
}
