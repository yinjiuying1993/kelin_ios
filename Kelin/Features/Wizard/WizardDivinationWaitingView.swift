import SwiftUI

struct WizardDivinationWaitingView: View {
  var submit: (() async -> WizardPeachSubmitOutcome)? = nil
  var onAbandon: () -> Void = {}
  var onSucceeded: (UUID) -> Void = { _ in }
  var onConflict: () -> Void = {}
  var onNotFound: () -> Void = {}

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var outerOrbit: Angle = .zero
  @State private var innerOrbit: Angle = .zero
  @State private var shimmerPhase: CGFloat = -1
  @State private var leftBob: CGFloat = 12
  @State private var centerBob: CGFloat = 0
  @State private var rightBob: CGFloat = 12
  @State private var failure: WizardWaitingFailure?
  @State private var didStart = false
  @State private var isLeaving = false

  var body: some View {
    VStack(spacing: 0) {
      header
      Spacer(minLength: 8)
      fanStage
      Spacer(minLength: 16)
      statusBlock
      Spacer(minLength: 28)
      progressCard
        .padding(.horizontal, KelinSpacing.pageHorizontal)
      Spacer(minLength: 48)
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
      Text(String(localized: "求签"))
        .kelinFont(KelinTypography.cardTitle)
        .foregroundStyle(KelinColor.textPrimary)
        .tracking(0.4)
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
        DivinationBaguaAstrolabe(outerOrbit: outerOrbit, innerOrbit: innerOrbit)

        HStack(spacing: 0) {
          signCard(
            badge: String(localized: "本卦"),
            title: String(localized: "象数演易"),
            subtitle: String(localized: "阴阳初布"),
            footer: String(localized: "六爻定"),
            accent: KelinColor.accentCold,
            width: 96,
            height: 144,
            corner: 12,
            rotation: -6,
            yOffset: leftBob,
            brokenLines: [],
            footerDotLeading: false
          )
          .zIndex(1)

          signCard(
            badge: String(localized: "动爻"),
            title: String(localized: "爻变渐凝"),
            subtitle: String(localized: "天道巡行"),
            footer: String(localized: "命机定动"),
            accent: KelinColor.accent,
            width: 112,
            height: 176,
            corner: 16,
            rotation: 0,
            yOffset: centerBob,
            brokenLines: [],
            footerDotLeading: false,
            isCenter: true
          )
          .zIndex(2)

          signCard(
            badge: String(localized: "变卦"),
            title: String(localized: "局相流转"),
            subtitle: String(localized: "气数归藏"),
            footer: String(localized: "变相成"),
            accent: KelinColor.accentWarm,
            width: 96,
            height: 144,
            corner: 12,
            rotation: 6,
            yOffset: rightBob,
            brokenLines: [3, 5],
            footerDotLeading: true
          )
          .zIndex(1)
        }
        .padding(.horizontal, 16)
      }
      .frame(height: 288)

      HStack(alignment: .top, spacing: 0) {
        Text(String(localized: "阴阳 · 本卦"))
          .frame(maxWidth: .infinity)
        VStack(spacing: 4) {
          Text(String(localized: "周易演数"))
            .kelinFont(KelinTypography.secondary)
            .foregroundStyle(KelinColor.primaryTint)
          Capsule()
            .fill(KelinColor.accent)
            .frame(width: 32, height: 2)
        }
        .frame(width: 112)
        Text(String(localized: "交感 · 变卦"))
          .frame(maxWidth: .infinity)
      }
      .kelinFont(KelinTypography.label)
      .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
      .multilineTextAlignment(.center)
      .padding(.horizontal, 32)
      .padding(.top, 32)
    }
  }

  private var statusBlock: some View {
    VStack(spacing: 0) {
      HStack(spacing: 6) {
        if failure == nil {
          WizardDivinationPulseDot()
        }
        Text(failure?.message ?? String(localized: "灵数定卦中 ✦"))
          .kelinFont(KelinTypography.label)
          .foregroundStyle(KelinColor.primaryTint)
          .tracking(0.8)
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 6)
      .background(KelinColor.accentSurface)
      .clipShape(Capsule())
      .shadow(color: KelinColor.accent.opacity(0.22), radius: 8)

      Text(String(localized: "阴阳相摩，八卦相荡，爻变渐次凝形…"))
        .kelinFont(KelinTypography.body)
        .foregroundStyle(KelinColor.textSecondary)
        .tracking(0.3)
        .padding(.top, 12)

      Text(failure == nil ? String(localized: "屏息凝神 · 卦辞即刻现身") : "")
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
        title: String(localized: "灵数起卦"),
        status: String(localized: "已具足"),
        statusColor: KelinColor.success,
        kind: .complete
      )
      progressStep(
        title: String(localized: "六爻布定"),
        status: String(localized: "推演中"),
        statusColor: KelinColor.accent,
        kind: .active
      )
      progressStep(
        title: String(localized: "周易解卦"),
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
                colors: [KelinColor.success, KelinColor.accent, KelinColor.accent],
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
  private func signCard(
    badge: String,
    title: String,
    subtitle: String,
    footer: String,
    accent: Color,
    width: CGFloat,
    height: CGFloat,
    corner: CGFloat,
    rotation: Double,
    yOffset: CGFloat,
    brokenLines: [Int],
    footerDotLeading: Bool,
    isCenter: Bool = false
  ) -> some View {
    let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)

    VStack(alignment: .leading, spacing: 0) {
      HStack {
        if isCenter {
          Image(systemName: "sparkle")
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(accent)
        } else if accent == KelinColor.accentWarm {
          Image(systemName: "sun.min")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(accent)
        } else {
          Image(systemName: "star.fill")
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(accent)
        }
        Spacer(minLength: 4)
        Text(badge)
          .font(.system(size: isCenter ? 10 : 9, weight: isCenter ? .semibold : .medium))
          .foregroundStyle(isCenter ? KelinColor.primaryTint : accent.opacity(0.8))
          .tracking(1.6)
      }

      Spacer(minLength: 4)

      VStack(spacing: 4) {
        ZStack {
          Circle()
            .fill(
              LinearGradient(
                colors: [accent.opacity(isCenter ? 0.25 : 0.2), KelinColor.surfacePrimary, Color(wizardHex: 0x171B28)],
                startPoint: .top,
                endPoint: .bottom
              )
            )
            .frame(width: 44, height: 44)
            .overlay {
              Circle().stroke(accent.opacity(isCenter ? 0.5 : 0.4), lineWidth: 1)
            }
          if isCenter {
            Text(String(localized: "爻"))
              .kelinFont(KelinTypography.pageTitle)
              .foregroundStyle(accent)
          } else {
            YaoLines(color: accent, brokenIndexes: brokenLines)
          }
        }
        Text(title)
          .font(.system(size: isCenter ? 15 : 13, weight: isCenter ? .bold : .semibold))
          .foregroundStyle(KelinColor.textPrimary)
          .tracking(2)
          .lineLimit(1)
          .minimumScaleFactor(0.8)
        Text(subtitle)
          .kelinFont(KelinTypography.label)
          .foregroundStyle(isCenter ? KelinColor.primaryTint.opacity(0.8) : KelinColor.textSecondary.opacity(0.8))
          .tracking(isCenter ? 1 : 0)
      }
      .frame(maxWidth: .infinity)

      Spacer(minLength: 4)

      HStack {
        if footerDotLeading {
          Circle().fill(accent.opacity(0.8)).frame(width: 6, height: 6)
          Spacer()
          Text(footer)
            .kelinFont(KelinTypography.label)
            .foregroundStyle(accent.opacity(0.6))
            .tracking(1)
        } else {
          Text(footer)
            .font(.system(size: isCenter ? 9 : 8, weight: .medium))
            .foregroundStyle(isCenter ? KelinColor.textSecondary : accent.opacity(0.6))
            .tracking(1)
          Spacer()
          Circle()
            .fill(accent)
            .frame(width: isCenter ? 8 : 6, height: isCenter ? 8 : 6)
            .shadow(color: accent.opacity(0.7), radius: 3)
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
    .overlay { shape.stroke(Color.white.opacity(0.1), lineWidth: 1) }
    .shadow(color: isCenter ? KelinColor.accent.opacity(0.22) : Color.black.opacity(0.35), radius: isCenter ? 16 : 12, y: 8)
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
    withAnimation(.easeInOut(duration: 4.5).repeatForever(autoreverses: true)) {
      leftBob = 6
    }
    withAnimation(.easeInOut(duration: 3.8).repeatForever(autoreverses: true).delay(0.4)) {
      centerBob = -8
    }
    withAnimation(.easeInOut(duration: 4.2).repeatForever(autoreverses: true).delay(0.8)) {
      rightBob = 6
    }
    withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
      shimmerPhase = 1
    }
  }
}

private struct YaoLines: View {
  var color: Color
  var brokenIndexes: [Int]

  var body: some View {
    VStack(spacing: 2) {
      ForEach(0..<6, id: \.self) { index in
        if brokenIndexes.contains(index) {
          HStack(spacing: 2) {
            Capsule().fill(color).frame(width: 8, height: 2)
            Capsule().fill(color).frame(width: 8, height: 2)
          }
        } else {
          Capsule().fill(color).frame(width: 20, height: 2)
        }
      }
    }
  }
}

/// 八卦星盘。稿中 SVG 是 400 坐标系，放进 340 的画布，比例 0.85。
private struct DivinationBaguaAstrolabe: View {
  var outerOrbit: Angle
  var innerOrbit: Angle

  private let canvas: CGFloat = 340
  private let scale: CGFloat = 340 / 400

  var body: some View {
    ZStack {
      Circle()
        .fill(
          LinearGradient(
            colors: [
              KelinColor.accent.opacity(0.15),
              KelinColor.accentCold.opacity(0.10),
              KelinColor.accentWarm.opacity(0.10)
            ],
            startPoint: .bottomLeading,
            endPoint: .topTrailing
          )
        )
        .blur(radius: 32)
        .opacity(0.2)

      outerRing
        .rotationEffect(outerOrbit)
        .opacity(0.35)
      innerRing
        .rotationEffect(innerOrbit)
        .opacity(0.35)
    }
    .frame(width: canvas, height: canvas)
    .allowsHitTesting(false)
  }

  private var outerRing: some View {
    ZStack {
      Circle()
        .stroke(KelinColor.accent.opacity(0.22), style: StrokeStyle(lineWidth: 0.8, dash: [3, 7]))
        .frame(width: 370 * scale, height: 370 * scale)
      Circle()
        .stroke(KelinColor.primaryTint.opacity(0.15), lineWidth: 0.6)
        .frame(width: 344 * scale, height: 344 * scale)

      ForEach(Array(glyphs.enumerated()), id: \.offset) { _, glyph in
        Text(glyph.text)
          .kelinFont(KelinTypography.label)
          .foregroundStyle(glyph.color)
          .opacity(0.55)
          .fixedSize()
          .position(x: glyph.point.x * scale, y: glyph.point.y * scale)
      }
    }
    .frame(width: canvas, height: canvas)
  }

  private var glyphs: [(text: String, color: Color, point: CGPoint)] {
    [
      (String(localized: "☰ 乾"), KelinColor.accentWarm, CGPoint(x: 200, y: 22)),
      (String(localized: "☱ 兑"), KelinColor.primaryTint, CGPoint(x: 326, y: 74)),
      (String(localized: "☲ 离"), KelinColor.accentWarm, CGPoint(x: 378, y: 200)),
      (String(localized: "☳ 震"), KelinColor.accent, CGPoint(x: 326, y: 326)),
      (String(localized: "☷ 坤"), KelinColor.accentCold, CGPoint(x: 200, y: 378)),
      (String(localized: "☶ 艮"), KelinColor.accent, CGPoint(x: 74, y: 326)),
      (String(localized: "☵ 坎"), KelinColor.accentCold, CGPoint(x: 22, y: 200)),
      (String(localized: "☴ 巽"), KelinColor.primaryTint, CGPoint(x: 74, y: 74))
    ]
  }

  private var innerRing: some View {
    ZStack {
      Circle()
        .stroke(KelinColor.accent.opacity(0.18), lineWidth: 0.8)
        .frame(width: 288 * scale, height: 288 * scale)
      Circle()
        .stroke(KelinColor.accentWarm.opacity(0.16), style: StrokeStyle(lineWidth: 0.8, dash: [4, 8]))
        .frame(width: 244 * scale, height: 244 * scale)
      Circle()
        .stroke(KelinColor.accentCold.opacity(0.14), lineWidth: 0.6)
        .frame(width: 204 * scale, height: 204 * scale)
      Circle()
        .stroke(KelinColor.accent.opacity(0.22), lineWidth: 0.8)
        .frame(width: 112 * scale, height: 112 * scale)
      Circle()
        .stroke(KelinColor.accentWarm.opacity(0.18), style: StrokeStyle(lineWidth: 0.6, dash: [2, 4]))
        .frame(width: 80 * scale, height: 80 * scale)
      DivinationWave()
        .stroke(KelinColor.primaryTint.opacity(0.25), lineWidth: 0.8)
        .frame(width: canvas, height: canvas)
      Circle()
        .fill(KelinColor.accent.opacity(0.35))
        .frame(width: 5 * scale, height: 5 * scale)
        .position(x: 200 * scale, y: 172 * scale)
      Circle()
        .fill(KelinColor.accentWarm.opacity(0.35))
        .frame(width: 5 * scale, height: 5 * scale)
        .position(x: 200 * scale, y: 228 * scale)
    }
    .frame(width: canvas, height: canvas)
  }
}

private struct DivinationWave: Shape {
  func path(in rect: CGRect) -> Path {
    let scale = rect.width / 340
    var path = Path()
    path.move(to: CGPoint(x: 170 * scale, y: 122.4 * scale))
    path.addCurve(
      to: CGPoint(x: 170 * scale, y: 170 * scale),
      control1: CGPoint(x: 196.35 * scale, y: 122.4 * scale),
      control2: CGPoint(x: 196.35 * scale, y: 170 * scale)
    )
    path.addCurve(
      to: CGPoint(x: 170 * scale, y: 217.6 * scale),
      control1: CGPoint(x: 143.65 * scale, y: 170 * scale),
      control2: CGPoint(x: 143.65 * scale, y: 217.6 * scale)
    )
    return path
  }
}

private struct WizardDivinationPulseDot: View {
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

#Preview("求签等待") {
  WizardDivinationWaitingView()
}
