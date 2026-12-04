import SwiftUI

struct WizardTarotWaitingView: View {
  var question: String = ""
  var submit: (() async -> WizardPeachSubmitOutcome)? = nil
  var onAbandon: () -> Void = {}
  var onSucceeded: (UUID) -> Void = { _ in }
  var onConflict: () -> Void = {}
  var onNotFound: () -> Void = {}

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var outerOrbit: Angle = .zero
  @State private var innerOrbit: Angle = .zero
  @State private var shimmerPhase: CGFloat = -1
  @State private var leftBob: CGFloat = 6
  @State private var centerBob: CGFloat = -6
  @State private var rightBob: CGFloat = 6
  @State private var failure: WizardWaitingFailure?
  @State private var didStart = false
  @State private var isLeaving = false

  var body: some View {
    VStack(spacing: 0) {
      header
      Spacer(minLength: 8)
      fanStage
      Spacer(minLength: 12)
      statusBlock
      Spacer(minLength: 24)
      progressCard
        .padding(.horizontal, KelinSpacing.pageHorizontal)
      Spacer(minLength: 24)
      footerNote
    }
    .padding(.bottom, 32)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(KelinColor.backgroundEdge)
    .toolbar(.hidden, for: .navigationBar)
    .navigationBarBackButtonHidden(true)
    .onAppear { startAnimations() }
    .accessibilityElement(children: .contain)
    .accessibilityValue(question)
    .task {
      guard !didStart, submit != nil else { return }
      didStart = true
      await run()
    }
    .onDisappear {
      guard !isLeaving else { return }
      onAbandon()
    }
  }

  private func run() async {
    guard let submit else { return }
    let outcome = await submit()
    switch outcome {
    case let .succeeded(id):
      isLeaving = true
      onSucceeded(id)
    case .abandoned:
      break
    case let .failed(failure):
      switch failure {
      case .conflict:
        isLeaving = true
        onConflict()
      case .notFound:
        isLeaving = true
        onNotFound()
      default:
        self.failure = failure
      }
    }
  }

  private var header: some View {
    ZStack {
      Text(String(localized: "塔罗"))
        .kelinFont(KelinTypography.pageTitle)
        .foregroundStyle(KelinColor.textPrimary)
        .tracking(0.5)
        .accessibilityAddTraits(.isHeader)

      HStack {
        Color.clear
          .frame(width: 44, height: 44)
        Spacer()
        Color.clear
          .frame(width: 44, height: 44)
      }
    }
    .padding(.horizontal, KelinSpacing.pageHorizontal)
    .frame(height: 44)
  }

  private var fanStage: some View {
    VStack(spacing: 0) {
      ZStack {
        TarotCelestialAstrolabe(outerOrbit: outerOrbit, innerOrbit: innerOrbit)

        HStack(spacing: -12) {
          tarotFanCard(
            role: String(localized: "I · 根由"),
            title: String(localized: "初因"),
            subtitle: String(localized: "因果 · 既往"),
            footer: String(localized: "溯初源"),
            icon: "drop.fill",
            accent: KelinColor.accentCold,
            width: 100,
            height: 162,
            rotation: -9,
            yOffset: leftBob,
            footerDotLeading: true
          )
          .zIndex(1)

          tarotFanCard(
            role: String(localized: "II · 现境"),
            title: String(localized: "局相"),
            subtitle: String(localized: "时序演易"),
            footer: String(localized: "灵识交感"),
            icon: "circle.hexagonpath.fill",
            accent: KelinColor.accent,
            width: 104,
            height: 168,
            rotation: 0,
            yOffset: centerBob,
            isCenter: true,
            footerDotLeading: false
          )
          .zIndex(2)

          tarotFanCard(
            role: String(localized: "III · 指引"),
            title: String(localized: "启示"),
            subtitle: String(localized: "运数 · 昭示"),
            footer: String(localized: "昭明路"),
            icon: "safari",
            accent: KelinColor.accentWarm,
            width: 100,
            height: 162,
            rotation: 9,
            yOffset: rightBob,
            footerDotLeading: false
          )
          .zIndex(1)
        }
        .padding(.horizontal, 8)
      }
      .frame(maxWidth: 360)
      .frame(height: 280)

      HStack(alignment: .top, spacing: 0) {
        Text(String(localized: "过往 · 溯源"))
          .frame(maxWidth: .infinity)
        VStack(spacing: 4) {
          Text(String(localized: "时序演易"))
            .kelinFont(KelinTypography.secondary)
            .foregroundStyle(KelinColor.primaryTint)
          Capsule()
            .fill(KelinColor.accent)
            .frame(width: 32, height: 2)
        }
        .frame(width: 112)
        Text(String(localized: "未来 · 昭示"))
          .frame(maxWidth: .infinity)
      }
      .kelinFont(KelinTypography.secondary)
      .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
      .multilineTextAlignment(.center)
      .padding(.horizontal, 32)
      .padding(.top, 24)
    }
  }

  private var statusBlock: some View {
    VStack(spacing: 0) {
      HStack(spacing: 6) {
        if failure == nil {
          WizardTarotPulseDot()
        }
        Text(failure?.message ?? String(localized: "感应抽牌中 ✦"))
          .kelinFont(KelinTypography.label)
          .foregroundStyle(KelinColor.primaryTint)
          .tracking(0.8)
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 6)
      .background(KelinColor.accentSurface)
      .clipShape(Capsule())
      .overlay {
        Capsule().stroke(KelinColor.accent.opacity(0.2), lineWidth: 1)
      }
      .shadow(color: KelinColor.accent.opacity(0.22), radius: 8)

      Text(String(localized: "三象已定：根由、现境与未来指引"))
        .kelinFont(KelinTypography.body)
        .foregroundStyle(KelinColor.textSecondary)
        .tracking(0.3)
        .padding(.top, 12)

      Text(failure == nil ? String(localized: "灵识正转化为深度牌意共鸣…") : "")
        .kelinFont(KelinTypography.secondary)
        .foregroundStyle(KelinColor.textSecondary)
        .fontWeight(.light)
        .padding(.top, 6)

      if let failure, failure.showsRetry {
        Button(String(localized: "再试一次")) {
          self.failure = nil
          Task { await run() }
        }
        .kelinFont(KelinTypography.secondary)
        .foregroundStyle(KelinColor.textPrimary)
        .frame(height: 44)
        .padding(.horizontal, 20)
        .background(KelinColor.surfaceSecondary)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
          RoundedRectangle(cornerRadius: 14, style: .continuous)
            .stroke(KelinColor.borderSubtle, lineWidth: 1)
        }
        .buttonStyle(.plain)
        .padding(.top, 16)
      }
    }
    .multilineTextAlignment(.center)
    .padding(.horizontal, KelinSpacing.pageHorizontal)
  }

  private var progressCard: some View {
    HStack(alignment: .top, spacing: 0) {
      progressStep(
        title: String(localized: "洗牌感应"),
        status: String(localized: "已具足"),
        statusColor: KelinColor.success,
        kind: .complete
      )
      progressStep(
        title: String(localized: "三牌抽定"),
        status: String(localized: "推演中"),
        statusColor: KelinColor.accent,
        kind: .active
      )
      progressStep(
        title: String(localized: "灵识撰意"),
        status: String(localized: "待显化"),
        statusColor: KelinColor.textSecondary.opacity(0.75),
        kind: .pending
      )
    }
    .background(alignment: .top) {
      GeometryReader { proxy in
        let inset = proxy.size.width / 6
        let trackWidth = max(0, proxy.size.width - inset * 2)
        ZStack(alignment: .leading) {
          Capsule()
            .fill(Color(wizardHex: 0x35343C))
            .frame(width: trackWidth, height: 2)
          Capsule()
            .fill(
              LinearGradient(
                colors: [
                  KelinColor.success,
                  KelinColor.accent,
                  KelinColor.primaryTint,
                  KelinColor.accent
                ],
                startPoint: .leading,
                endPoint: .trailing
              )
            )
            .frame(width: trackWidth * 0.5, height: 2)
            .offset(x: reduceMotion ? 0 : shimmerPhase * 24)
            .mask(alignment: .leading) {
              Capsule().frame(width: trackWidth * 0.5, height: 2)
            }
        }
        .frame(width: trackWidth, height: 2)
        .position(x: proxy.size.width / 2, y: 12)
      }
    }
    .padding(KelinSpacing.standard)
    .background(KelinColor.surfacePrimary.opacity(0.7))
    .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    .overlay {
      RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous)
        .stroke(Color.white.opacity(0.1), lineWidth: 1)
    }
    .shadow(color: Color.black.opacity(0.25), radius: 12, y: 4)
  }

  private enum ProgressStepKind {
    case complete
    case active
    case pending
  }

  @ViewBuilder
  private func progressStep(
    title: String,
    status: String,
    statusColor: Color,
    kind: ProgressStepKind
  ) -> some View {
    VStack(spacing: 0) {
      ZStack {
        switch kind {
        case .complete:
          Circle()
            .fill(KelinColor.success)
            .frame(width: 24, height: 24)
            .shadow(color: KelinColor.success.opacity(0.6), radius: 6)
          Image(systemName: "checkmark")
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(KelinColor.backgroundBase)
        case .active:
          Circle()
            .fill(KelinColor.accent)
            .frame(width: 24, height: 24)
            .shadow(color: KelinColor.accent.opacity(0.55), radius: 8)
          Circle()
            .fill(KelinColor.textPrimary)
            .frame(width: 8, height: 8)
          if !reduceMotion {
            Circle()
              .stroke(KelinColor.accent.opacity(0.55), lineWidth: 1)
              .frame(width: 30, height: 30)
              .scaleEffect(1.15)
              .opacity(0.35)
          }
        case .pending:
          Circle()
            .fill(Color(wizardHex: 0x35343C))
            .frame(width: 24, height: 24)
          Circle()
            .fill(KelinColor.textSecondary.opacity(0.5))
            .frame(width: 6, height: 6)
        }
      }
      .frame(width: 24, height: 24)

      Text(title)
        .font(.system(size: 12, weight: kind == .active ? .medium : .regular))
        .foregroundStyle(kind == .pending ? KelinColor.textSecondary.opacity(0.6) : KelinColor.textPrimary)
        .padding(.top, 8)
      Text(status)
        .kelinFont(KelinTypography.label)
        .foregroundStyle(statusColor)
    }
    .frame(maxWidth: .infinity)
  }

  private var footerNote: some View {
    HStack(spacing: 6) {
      Image(systemName: "lock.fill")
        .font(.system(size: 12))
        .foregroundStyle(KelinColor.textSecondary.opacity(0.8))
      Text(String(localized: "全沉浸静谧解卦 · 无声伴随"))
        .kelinFont(KelinTypography.label)
        .foregroundStyle(KelinColor.textSecondary.opacity(0.8))
        .tracking(0.4)
    }
    .padding(.horizontal, KelinSpacing.pageHorizontal)
    .padding(.bottom, 8)
  }

  @ViewBuilder
  private func tarotFanCard(
    role: String,
    title: String,
    subtitle: String,
    footer: String,
    icon: String,
    accent: Color,
    width: CGFloat,
    height: CGFloat,
    rotation: Double,
    yOffset: CGFloat,
    isCenter: Bool = false,
    footerDotLeading: Bool
  ) -> some View {
    let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)

    VStack(alignment: .leading, spacing: 0) {
      HStack {
        Text(role)
          .font(.system(size: 9, weight: isCenter ? .semibold : .medium))
          .foregroundStyle(isCenter ? KelinColor.primaryTint : accent.opacity(0.85))
          .tracking(1.2)
          .lineLimit(1)
          .minimumScaleFactor(0.8)
        Spacer(minLength: 2)
        Image(systemName: isCenter ? "sun.max.fill" : (footerDotLeading ? "sparkles" : "sun.max"))
          .font(.system(size: isCenter ? 15 : 12, weight: .medium))
          .foregroundStyle(accent)
      }

      Spacer(minLength: 4)

      VStack(spacing: 4) {
        ZStack {
          if isCenter, !reduceMotion {
            Circle()
              .stroke(KelinColor.accent.opacity(0.3), lineWidth: 1)
              .frame(width: 52, height: 52)
              .scaleEffect(1.08)
              .opacity(0.25)
          }
          Circle()
            .fill((isCenter ? KelinColor.accentSurface : accent).opacity(isCenter ? 0.8 : 0.1))
            .frame(width: isCenter ? 48 : 36, height: isCenter ? 48 : 36)
            .overlay {
              Circle().stroke(accent.opacity(isCenter ? 0.45 : 0.25), lineWidth: 1)
            }
          Image(systemName: icon)
            .font(.system(size: isCenter ? 22 : 18, weight: .medium))
            .foregroundStyle(accent)
            .shadow(color: isCenter ? KelinColor.primaryTint.opacity(0.5) : .clear, radius: 6)
        }

        Text(title)
          .font(.system(size: isCenter ? 15 : 13, weight: isCenter ? .bold : .semibold))
          .foregroundStyle(KelinColor.textPrimary)
          .tracking(2)

        Text(subtitle)
          .kelinFont(KelinTypography.label)
          .foregroundStyle(isCenter ? KelinColor.primaryTint.opacity(0.8) : KelinColor.textSecondary.opacity(0.8))
          .tracking(isCenter ? 1 : 0)
      }
      .frame(maxWidth: .infinity)

      Spacer(minLength: 4)

      HStack {
        if footerDotLeading {
          Text(footer)
            .kelinFont(KelinTypography.label)
            .foregroundStyle(accent.opacity(0.7))
            .tracking(1)
          Spacer()
          Circle()
            .fill(accent)
            .frame(width: 6, height: 6)
            .shadow(color: accent.opacity(0.8), radius: 4)
        } else {
          Circle()
            .fill(accent)
            .frame(width: 6, height: 6)
            .shadow(color: accent.opacity(0.8), radius: 4)
          Spacer()
          Text(footer)
            .font(.system(size: isCenter ? 9 : 8, weight: .medium))
            .foregroundStyle(isCenter ? KelinColor.textSecondary : accent.opacity(0.7))
            .tracking(1)
        }
      }
    }
    .padding(isCenter ? 12 : 10)
    .frame(width: width, height: height)
    .background {
      LinearGradient(
        colors: [
          (isCenter ? KelinColor.accentSurface : KelinColor.surfaceSecondary).opacity(0.95),
          KelinColor.surfacePrimary,
          Color(wizardHex: 0x171B28)
        ],
        startPoint: .top,
        endPoint: .bottom
      )
    }
    .clipShape(shape)
    .overlay {
      shape.stroke(Color.white.opacity(isCenter ? 0.15 : 0.1), lineWidth: 1)
    }
  .shadow(
      color: isCenter ? KelinColor.accent.opacity(0.28) : Color.black.opacity(0.35),
      radius: isCenter ? 16 : 12,
      y: isCenter ? 8 : 6
    )
    .scaleEffect(isCenter ? 1.05 : 1)
    .rotationEffect(.degrees(rotation), anchor: isCenter ? .center : .bottom)
    .offset(y: yOffset)
  }

  private func startAnimations() {
    guard !reduceMotion else { return }

    withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
      outerOrbit = .degrees(360)
    }
    withAnimation(.linear(duration: 28).repeatForever(autoreverses: false)) {
      innerOrbit = .degrees(-360)
    }
    withAnimation(.easeInOut(duration: 4.2).repeatForever(autoreverses: true)) {
      leftBob = 1
    }
    withAnimation(.easeInOut(duration: 3.8).repeatForever(autoreverses: true)) {
      centerBob = -10
    }
    withAnimation(.easeInOut(duration: 4.4).repeatForever(autoreverses: true)) {
      rightBob = 1
    }
    withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
      shimmerPhase = 1
    }
  }
}

/// 340×340 星盘，坐标与稿中 SVG viewBox 一致。
/// 外圈 20 秒顺时针，内圈 28 秒逆时针；整层线稿透明度为 0.25。
private struct TarotCelestialAstrolabe: View {
  var outerOrbit: Angle
  var innerOrbit: Angle

  private let canvas: CGFloat = 340

  private var glyphs: [(text: String, color: Color, point: CGPoint)] {
    [
      (String(localized: "✦ 星辰"), KelinColor.accentWarm, CGPoint(x: 170, y: 20)),
      (String(localized: "月相 ☽"), KelinColor.primaryTint, CGPoint(x: 276, y: 64)),
      (String(localized: "☉ 太阳"), KelinColor.accentWarm, CGPoint(x: 320, y: 170)),
      (String(localized: "命运 ☿"), KelinColor.accent, CGPoint(x: 276, y: 276)),
      (String(localized: "世界 ♁"), KelinColor.accentCold, CGPoint(x: 170, y: 320)),
      (String(localized: "节制 ♃"), KelinColor.accent, CGPoint(x: 64, y: 276)),
      (String(localized: "隐士 ♄"), KelinColor.accentCold, CGPoint(x: 20, y: 170)),
      (String(localized: "魔术 ♅"), KelinColor.primaryTint, CGPoint(x: 64, y: 64))
    ]
  }

  var body: some View {
    ZStack {
      Circle()
        .fill(
          LinearGradient(
            colors: [
              KelinColor.accent.opacity(0.10),
              KelinColor.accentCold.opacity(0.05),
              KelinColor.accentWarm.opacity(0.05)
            ],
            startPoint: .bottomLeading,
            endPoint: .topTrailing
          )
        )
        .blur(radius: 48)
        .opacity(0.25)

      ZStack {
        outerRing
          .rotationEffect(outerOrbit)
        innerRing
          .rotationEffect(innerOrbit)
      }
      .opacity(0.25)
    }
    .frame(width: canvas, height: canvas)
    .allowsHitTesting(false)
  }

  private var outerRing: some View {
    ZStack {
      ring(diameter: 316, color: KelinColor.accent.opacity(0.3), lineWidth: 0.8, dash: [3, 7])
      ring(diameter: 292, color: KelinColor.primaryTint.opacity(0.2), lineWidth: 0.6, dash: [])
      ring(diameter: 264, color: KelinColor.accentCold.opacity(0.25), lineWidth: 0.6, dash: [1, 5])

      ForEach(Array(glyphs.enumerated()), id: \.offset) { _, glyph in
        Text(glyph.text)
          .kelinFont(KelinTypography.label)
          .foregroundStyle(glyph.color)
          .opacity(0.65)
          .fixedSize()
          .position(x: glyph.point.x, y: glyph.point.y)
      }
    }
    .frame(width: canvas, height: canvas)
  }

  private var innerRing: some View {
    ZStack {
      ring(diameter: 232, color: KelinColor.accent.opacity(0.22), lineWidth: 0.8, dash: [])
      ring(diameter: 196, color: KelinColor.accentWarm.opacity(0.2), lineWidth: 0.8, dash: [4, 8])
      ring(diameter: 164, color: KelinColor.accentCold.opacity(0.18), lineWidth: 0.6, dash: [])

      AstrolabePolygon(points: [
        CGPoint(x: 170, y: 138),
        CGPoint(x: 198, y: 186),
        CGPoint(x: 142, y: 186)
      ])
      .stroke(KelinColor.primaryTint.opacity(0.3), lineWidth: 0.8)
      .frame(width: canvas, height: canvas)

      AstrolabePolygon(points: [
        CGPoint(x: 170, y: 202),
        CGPoint(x: 198, y: 154),
        CGPoint(x: 142, y: 154)
      ])
      .stroke(KelinColor.accent.opacity(0.3), lineWidth: 0.8)
      .frame(width: canvas, height: canvas)

      dot(color: KelinColor.accent.opacity(0.4), diameter: 5, at: CGPoint(x: 170, y: 144))
      dot(color: KelinColor.accentWarm.opacity(0.4), diameter: 5, at: CGPoint(x: 170, y: 196))
      dot(color: KelinColor.accentCold.opacity(0.3), diameter: 4, at: CGPoint(x: 118, y: 170))
      dot(color: KelinColor.primaryTint.opacity(0.3), diameter: 4, at: CGPoint(x: 222, y: 170))
    }
    .frame(width: canvas, height: canvas)
  }

  private func ring(diameter: CGFloat, color: Color, lineWidth: CGFloat, dash: [CGFloat]) -> some View {
    Circle()
      .stroke(color, style: StrokeStyle(lineWidth: lineWidth, dash: dash))
      .frame(width: diameter, height: diameter)
  }

  private func dot(color: Color, diameter: CGFloat, at point: CGPoint) -> some View {
    Circle()
      .fill(color)
      .frame(width: diameter, height: diameter)
      .position(point)
  }
}

private struct AstrolabePolygon: Shape {
  var points: [CGPoint]

  func path(in rect: CGRect) -> Path {
    var path = Path()
    guard let first = points.first else { return path }
    path.move(to: first)
    for point in points.dropFirst() {
      path.addLine(to: point)
    }
    path.closeSubpath()
    return path
  }
}

private struct WizardTarotPulseDot: View {
  @State private var pulse = false

  var body: some View {
    ZStack {
      Circle()
        .fill(KelinColor.accent)
        .frame(width: 8, height: 8)
        .scaleEffect(pulse ? 1.6 : 1)
        .opacity(pulse ? 0 : 0.8)
      Circle()
        .fill(KelinColor.accent)
        .frame(width: 8, height: 8)
    }
    .onAppear {
      withAnimation(.easeOut(duration: 1.2).repeatForever(autoreverses: false)) {
        pulse = true
      }
    }
  }
}

#Preview("塔罗等待") {
  WizardTarotWaitingView(question: "最近是否适合换工作？")
}