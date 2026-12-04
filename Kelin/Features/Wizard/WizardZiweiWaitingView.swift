import SwiftUI

struct WizardZiweiWaitingView: View {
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
      Text(String(localized: "紫微"))
        .kelinFont(KelinTypography.pageTitle)
        .foregroundStyle(KelinColor.textPrimary)
        .tracking(0.5)
        .accessibilityAddTraits(.isHeader)

      HStack {
        Color.clear.frame(width: 44, height: 44)
        Spacer()
        Color.clear.frame(width: 44, height: 44)
      }
    }
    .padding(.horizontal, KelinSpacing.pageHorizontal)
    .frame(height: 44)
  }

  private var fanStage: some View {
    VStack(spacing: 0) {
      ZStack {
        ZiweiCelestialAstrolabe(outerOrbit: outerOrbit, innerOrbit: innerOrbit)

        HStack(spacing: -12) {
          starCard(
            role: String(localized: "I · 垣宿"),
            title: String(localized: "天相"),
            subtitle: String(localized: "印星 · 辅垣"),
            footer: String(localized: "辅翼"),
            icon: "scale.3d",
            accent: KelinColor.accentCold,
            width: 100,
            height: 162,
            rotation: -9,
            yOffset: leftBob,
            footerDotLeading: false
          )
          .zIndex(1)

          starCard(
            role: String(localized: "主星 · 帝极"),
            title: String(localized: "紫微"),
            subtitle: String(localized: "帝极星宗"),
            footer: String(localized: "灵识交感"),
            icon: "circle.hexagonpath.fill",
            accent: KelinColor.accent,
            width: 104,
            height: 168,
            rotation: 0,
            yOffset: centerBob,
            footerDotLeading: false,
            isCenter: true
          )
          .zIndex(2)

          starCard(
            role: String(localized: "II · 库垣"),
            title: String(localized: "天府"),
            subtitle: String(localized: "库星 · 禄垣"),
            footer: String(localized: "令库"),
            icon: "shield",
            accent: KelinColor.accentWarm,
            width: 100,
            height: 162,
            rotation: 9,
            yOffset: rightBob,
            footerDotLeading: true
          )
          .zIndex(1)
        }
        .padding(.horizontal, 8)
      }
      .frame(maxWidth: 360)
      .frame(height: 280)

      HStack(alignment: .top, spacing: 0) {
        Text(String(localized: "星宿 · 罗布"))
          .frame(maxWidth: .infinity)
        VStack(spacing: 4) {
          Text(String(localized: "宫垣演易"))
            .kelinFont(KelinTypography.secondary)
            .foregroundStyle(KelinColor.primaryTint)
          Capsule()
            .fill(KelinColor.accent)
            .frame(width: 32, height: 2)
        }
        .frame(width: 112)
        Text(String(localized: "命盘 · 昭示"))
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
          WizardZiweiPulseDot()
        }
        Text(failure?.message ?? String(localized: "斗数推演中 ✦"))
          .kelinFont(KelinTypography.label)
          .foregroundStyle(KelinColor.primaryTint)
          .tracking(0.8)
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 6)
      .background(KelinColor.accentSurface)
      .clipShape(Capsule())
      .overlay { Capsule().stroke(KelinColor.accent.opacity(0.2), lineWidth: 1) }
      .shadow(color: KelinColor.accent.opacity(0.22), radius: 8)

      Text(String(localized: "紫微入命：十二宫星轨交织定盘"))
        .kelinFont(KelinTypography.body)
        .foregroundStyle(KelinColor.textSecondary)
        .tracking(0.3)
        .padding(.top, 12)

      Text(failure == nil ? String(localized: "灵识正转化为主星三垣深度共鸣…") : "")
        .kelinFont(KelinTypography.secondary)
        .foregroundStyle(KelinColor.textSecondary)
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
        title: String(localized: "排布命盘"),
        status: String(localized: "已具足"),
        statusColor: KelinColor.success,
        kind: .complete
      )
      progressStep(
        title: String(localized: "十二宫位"),
        status: String(localized: "推演中"),
        statusColor: KelinColor.accent,
        kind: .active
      )
      progressStep(
        title: String(localized: "三段解意"),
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
                colors: [KelinColor.success, KelinColor.accent, KelinColor.primaryTint, KelinColor.accent],
                startPoint: .leading,
                endPoint: .trailing
              )
            )
            .frame(width: trackWidth * 0.5, height: 2)
            .offset(x: reduceMotion ? 0 : shimmerPhase * 24)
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
      Text(String(localized: "全沉浸静谧推算 · 无声伴随"))
        .kelinFont(KelinTypography.label)
        .foregroundStyle(KelinColor.textSecondary.opacity(0.8))
        .tracking(0.4)
    }
    .padding(.horizontal, KelinSpacing.pageHorizontal)
    .padding(.bottom, 8)
  }

  @ViewBuilder
  private func starCard(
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
    footerDotLeading: Bool,
    isCenter: Bool = false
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
        Image(systemName: isCenter ? "star.fill" : (footerDotLeading ? "sun.max" : "sparkles"))
          .font(.system(size: isCenter ? 15 : 12, weight: .medium))
          .foregroundStyle(accent)
      }

      Spacer(minLength: 4)

      VStack(spacing: 4) {
        ZStack {
          Circle()
            .fill((isCenter ? KelinColor.accentSurface : accent).opacity(isCenter ? 0.8 : 0.1))
            .frame(width: isCenter ? 48 : 36, height: isCenter ? 48 : 36)
            .overlay { Circle().stroke(accent.opacity(isCenter ? 0.45 : 0.25), lineWidth: 1) }
          Image(systemName: icon)
            .font(.system(size: isCenter ? 22 : 18, weight: .medium))
            .foregroundStyle(accent)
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
          Circle().fill(accent).frame(width: 6, height: 6).shadow(color: accent.opacity(0.8), radius: 4)
          Spacer()
          Text(footer)
            .kelinFont(KelinTypography.label)
            .foregroundStyle(accent.opacity(0.7))
            .tracking(1)
        } else {
          Text(footer)
            .font(.system(size: isCenter ? 9 : 8, weight: .medium))
            .foregroundStyle(isCenter ? KelinColor.textSecondary : accent.opacity(0.7))
            .tracking(1)
          Spacer()
          Circle()
            .fill(accent)
            .frame(width: isCenter ? 8 : 6, height: isCenter ? 8 : 6)
            .shadow(color: accent.opacity(0.8), radius: 4)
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
    .overlay { shape.stroke(Color.white.opacity(isCenter ? 0.15 : 0.1), lineWidth: 1) }
    .shadow(color: isCenter ? KelinColor.accent.opacity(0.28) : Color.black.opacity(0.35), radius: isCenter ? 16 : 12, y: 8)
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

private struct ZiweiCelestialAstrolabe: View {
  var outerOrbit: Angle
  var innerOrbit: Angle

  private let canvas: CGFloat = 340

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

      outerRing.rotationEffect(outerOrbit).opacity(0.30)
      innerRing.rotationEffect(innerOrbit).opacity(0.30)
    }
    .frame(width: canvas, height: canvas)
    .allowsHitTesting(false)
  }

  private var outerRing: some View {
    ZStack {
      Circle()
        .stroke(KelinColor.accent.opacity(0.3), style: StrokeStyle(lineWidth: 0.8, dash: [3, 7]))
        .frame(width: 316, height: 316)
      Circle()
        .stroke(KelinColor.primaryTint.opacity(0.2), lineWidth: 0.6)
        .frame(width: 292, height: 292)
      Circle()
        .stroke(KelinColor.accentCold.opacity(0.25), style: StrokeStyle(lineWidth: 0.6, dash: [1, 5]))
        .frame(width: 264, height: 264)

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

  private var glyphs: [(text: String, color: Color, point: CGPoint)] {
    [
      (String(localized: "命宫 ✦"), KelinColor.primaryTint, CGPoint(x: 170, y: 20)),
      (String(localized: "财帛 ☽"), KelinColor.accent, CGPoint(x: 276, y: 64)),
      (String(localized: "官禄 ☉"), KelinColor.accentWarm, CGPoint(x: 320, y: 170)),
      (String(localized: "夫妻 ☿"), KelinColor.accent, CGPoint(x: 276, y: 276)),
      (String(localized: "福德 ♁"), KelinColor.accentCold, CGPoint(x: 170, y: 320)),
      (String(localized: "迁移 ♃"), KelinColor.accent, CGPoint(x: 64, y: 276)),
      (String(localized: "疾厄 ♄"), KelinColor.accentCold, CGPoint(x: 20, y: 170)),
      (String(localized: "田宅 ♅"), KelinColor.primaryTint, CGPoint(x: 64, y: 64))
    ]
  }

  private var innerRing: some View {
    ZStack {
      Circle()
        .stroke(KelinColor.accent.opacity(0.22), lineWidth: 0.8)
        .frame(width: 232, height: 232)
      Circle()
        .stroke(KelinColor.accentWarm.opacity(0.2), style: StrokeStyle(lineWidth: 0.8, dash: [4, 8]))
        .frame(width: 196, height: 196)
      Circle()
        .stroke(KelinColor.accentCold.opacity(0.18), lineWidth: 0.6)
        .frame(width: 164, height: 164)
      ZiweiAstrolabePolygon(points: [
        CGPoint(x: 170, y: 138), CGPoint(x: 198, y: 186), CGPoint(x: 142, y: 186)
      ])
      .stroke(KelinColor.primaryTint.opacity(0.3), lineWidth: 0.8)
      .frame(width: canvas, height: canvas)
      ZiweiAstrolabePolygon(points: [
        CGPoint(x: 170, y: 202), CGPoint(x: 198, y: 154), CGPoint(x: 142, y: 154)
      ])
      .stroke(KelinColor.accent.opacity(0.3), lineWidth: 0.8)
      .frame(width: canvas, height: canvas)
      dot(KelinColor.accent.opacity(0.4), 5, CGPoint(x: 170, y: 144))
      dot(KelinColor.accentWarm.opacity(0.4), 5, CGPoint(x: 170, y: 196))
      dot(KelinColor.accentCold.opacity(0.3), 4, CGPoint(x: 118, y: 170))
      dot(KelinColor.primaryTint.opacity(0.3), 4, CGPoint(x: 222, y: 170))
    }
    .frame(width: canvas, height: canvas)
  }

  private func dot(_ color: Color, _ diameter: CGFloat, _ point: CGPoint) -> some View {
    Circle().fill(color).frame(width: diameter, height: diameter).position(point)
  }
}

private struct ZiweiAstrolabePolygon: Shape {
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

private struct WizardZiweiPulseDot: View {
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

#Preview("紫微等待") {
  WizardZiweiWaitingView()
}
