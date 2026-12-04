import SwiftUI

struct WizardPeachWaitingView: View {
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
      Text(String(localized: "桃花"))
        .font(.system(size: 20, weight: .bold))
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
        PeachCelestialAstrolabe(outerOrbit: outerOrbit, innerOrbit: innerOrbit)

        HStack(spacing: -16) {
          peachCard(
            header: String(localized: "年月·岁律"),
            headerMark: "★",
            title: String(localized: "岁律"),
            subtitle: String(localized: "天元星盘"),
            footer: String(localized: "五行象"),
            accent: KelinColor.accentCold,
            rotation: -9,
            yOffset: leftBob,
            anchor: .bottomTrailing,
            footerDotLeading: false,
            mark: .compass
          )
          .zIndex(1)

          peachCard(
            header: String(localized: "命元"),
            headerMark: nil,
            title: String(localized: "命元"),
            subtitle: String(localized: "乾坤衍道"),
            footer: String(localized: "阴阳调和"),
            accent: KelinColor.accent,
            rotation: 0,
            yOffset: centerBob,
            anchor: .center,
            footerDotLeading: false,
            mark: .infinity,
            isCenter: true
          )
          .zIndex(2)

          peachCard(
            header: String(localized: "时柱·缘相"),
            headerMark: "☼",
            title: String(localized: "宿缘"),
            subtitle: String(localized: "红线溯源"),
            footer: String(localized: "因缘聚"),
            accent: KelinColor.accentWarm,
            rotation: 9,
            yOffset: rightBob,
            anchor: .bottomLeading,
            footerDotLeading: true,
            mark: .triad
          )
          .zIndex(1)
        }
        .padding(.horizontal, 16)
      }
      .frame(height: 288)

      HStack(alignment: .top, spacing: 0) {
        Text(String(localized: "年月 · 岁宿"))
          .frame(maxWidth: .infinity)
        VStack(spacing: 4) {
          Text(String(localized: "四柱演易"))
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(KelinColor.primaryTint)
          Capsule()
            .fill(KelinColor.accent)
            .frame(width: 32, height: 2)
        }
        .frame(width: 112)
        Text(String(localized: "时柱 · 缘相"))
          .frame(maxWidth: .infinity)
      }
      .font(.system(size: 12, weight: .medium))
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
          WizardPeachPulseDot()
        }
        Text(failure?.message ?? String(localized: "星宿推行中 ✦"))
          .font(.system(size: 12, weight: .medium))
          .foregroundStyle(KelinColor.primaryTint)
          .tracking(0.8)
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 6)
      .background(KelinColor.accentSurface)
      .clipShape(Capsule())
      .shadow(color: KelinColor.accent.opacity(0.22), radius: 8)

      Text(String(localized: "干支相生，五行流转，四柱红线正溯源显化…"))
        .font(.system(size: 15))
        .foregroundStyle(KelinColor.textSecondary)
        .tracking(0.3)
        .padding(.top, 12)

      Text(failure == nil ? String(localized: "感受心念律动 · 缘相即刻现身") : "")
        .font(.system(size: 13, weight: .light))
        .foregroundStyle(KelinColor.textSecondary)
        .padding(.top, 6)

      if let failure, failure.showsRetry {
        Button(String(localized: "再试一次")) {
          self.failure = nil
          Task { await run() }
        }
        .font(.system(size: 13))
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
        title: String(localized: "生辰排盘"),
        status: String(localized: "已具足"),
        statusColor: KelinColor.success,
        kind: .complete
      )
      progressStep(
        title: String(localized: "四柱定局"),
        status: String(localized: "推演中"),
        statusColor: KelinColor.accent,
        kind: .active
      )
      progressStep(
        title: String(localized: "红线解意"),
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

  private enum CardMark {
    case compass
    case infinity
    case triad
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
        .font(.system(size: 10, weight: .medium))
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
        .font(.system(size: 11, weight: .medium))
        .foregroundStyle(KelinColor.textSecondary.opacity(0.8))
        .tracking(0.4)
    }
    .padding(.horizontal, KelinSpacing.pageHorizontal)
    .padding(.bottom, 8)
  }

  @ViewBuilder
  private func peachCard(
    header: String,
    headerMark: String?,
    title: String,
    subtitle: String,
    footer: String,
    accent: Color,
    rotation: Double,
    yOffset: CGFloat,
    anchor: UnitPoint,
    footerDotLeading: Bool,
    mark: CardMark,
    isCenter: Bool = false
  ) -> some View {
    let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)

    VStack(alignment: .leading, spacing: 0) {
      HStack {
        HStack(spacing: 4) {
          if isCenter {
            Image(systemName: "sparkle")
              .font(.system(size: 11, weight: .medium))
              .foregroundStyle(Color(wizardHex: 0xFDE68A))
          } else if let headerMark {
            Text(headerMark)
              .font(.system(size: 9))
              .foregroundStyle(accent.opacity(0.8))
          }
          Text(header)
            .font(.system(size: isCenter ? 10 : 9, weight: .medium))
            .foregroundStyle(isCenter ? Color(wizardHex: 0xFDE68A).opacity(0.9) : accent.opacity(0.8))
            .tracking(1.6)
            .lineLimit(1)
        }
        Spacer(minLength: 4)
        if isCenter {
          Circle()
            .fill(KelinColor.accent)
            .frame(width: 6, height: 6)
            .shadow(color: KelinColor.accent.opacity(0.8), radius: 4)
        }
      }

      Spacer(minLength: 4)

      VStack(spacing: 4) {
        cardMark(mark, accent: accent)
        Text(title)
          .font(.system(size: isCenter ? 17 : 15, weight: isCenter ? .bold : .semibold))
          .foregroundStyle(isCenter ? Color.white : KelinColor.textPrimary)
          .tracking(2)
        Text(subtitle)
          .font(.system(size: 10))
          .foregroundStyle(isCenter ? Color.white.opacity(0.7) : KelinColor.textSecondary.opacity(0.6))
          .tracking(isCenter ? 1 : 0)
      }
      .frame(maxWidth: .infinity)

      Spacer(minLength: 4)

      HStack {
        if footerDotLeading {
          Circle()
            .fill(accent.opacity(0.8))
            .frame(width: 6, height: 6)
            .shadow(color: accent.opacity(0.7), radius: 3)
          Spacer()
          Text(footer)
            .font(.system(size: 9, weight: .medium))
            .foregroundStyle(accent.opacity(0.6))
            .tracking(1)
        } else {
          Text(footer)
            .font(.system(size: 9, weight: .medium))
            .foregroundStyle(isCenter ? KelinColor.textSecondary.opacity(0.7) : accent.opacity(0.6))
            .tracking(1.4)
          Spacer()
          Circle()
            .fill(isCenter ? KelinColor.accent : accent.opacity(0.8))
            .frame(width: 6, height: 6)
            .shadow(color: (isCenter ? KelinColor.accent : accent).opacity(0.7), radius: 3)
        }
      }
      .padding(.top, isCenter ? 6 : 0)
      .overlay(alignment: .top) {
        if isCenter {
          Rectangle()
            .fill(Color.white.opacity(0.05))
            .frame(height: 1)
        }
      }
    }
    .padding(12)
    .frame(width: 112, height: 180)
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
      shape.stroke(isCenter ? KelinColor.accent.opacity(0.6) : Color.white.opacity(0.1), lineWidth: 1)
    }
    .shadow(
      color: isCenter ? KelinColor.accent.opacity(0.28) : Color.black.opacity(0.35),
      radius: isCenter ? 16 : 12,
      y: 8
    )
    .scaleEffect(isCenter ? 1.03 : 1)
    .rotationEffect(.degrees(rotation), anchor: anchor)
    .offset(y: yOffset)
  }

  @ViewBuilder
  private func cardMark(_ mark: CardMark, accent: Color) -> some View {
    switch mark {
    case .compass:
      ZStack {
        Circle()
          .stroke(accent.opacity(0.9), style: StrokeStyle(lineWidth: 1.2, dash: [2, 2]))
          .frame(width: 22, height: 22)
        Circle()
          .stroke(accent.opacity(0.9), lineWidth: 1.2)
          .frame(width: 12, height: 12)
        Circle()
          .fill(accent.opacity(0.9))
          .frame(width: 3, height: 3)
      }
      .frame(width: 24, height: 24)
    case .infinity:
      ZStack {
        Circle()
          .fill(KelinColor.accentSurface.opacity(0.9))
          .frame(width: 36, height: 36)
          .overlay {
            Circle().stroke(KelinColor.accent.opacity(0.4), lineWidth: 1)
          }
        Image(systemName: "infinity")
          .font(.system(size: 16, weight: .medium))
          .foregroundStyle(KelinColor.accent)
      }
    case .triad:
      ZStack {
        Circle().fill(accent.opacity(0.4)).frame(width: 4, height: 4).offset(x: -7, y: -5)
        Circle().fill(accent.opacity(0.4)).frame(width: 4, height: 4).offset(x: 7, y: -5)
        Circle().fill(accent.opacity(0.7)).frame(width: 5, height: 5).offset(y: 6)
      }
      .frame(width: 24, height: 24)
      .overlay {
        Circle()
          .stroke(accent.opacity(0.9), style: StrokeStyle(lineWidth: 1.2, dash: [1, 2]))
          .frame(width: 22, height: 22)
      }
    }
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
      leftBob = 2
    }
    withAnimation(.easeInOut(duration: 4.2).repeatForever(autoreverses: true).delay(0.3)) {
      centerBob = -10
    }
    withAnimation(.easeInOut(duration: 4.2).repeatForever(autoreverses: true).delay(0.6)) {
      rightBob = 2
    }
    withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
      shimmerPhase = 1
    }
  }
}

private struct PeachCelestialAstrolabe: View {
  var outerOrbit: Angle
  var innerOrbit: Angle

  private let canvas: CGFloat = 340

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

      ZStack {
        outerRing.rotationEffect(outerOrbit)
        innerRing.rotationEffect(innerOrbit)
      }
      .opacity(0.2)
    }
    .frame(width: canvas, height: canvas)
    .allowsHitTesting(false)
  }

  private var outerRing: some View {
    ZStack {
      Circle()
        .stroke(KelinColor.accent.opacity(0.2), style: StrokeStyle(lineWidth: 0.8, dash: [3, 7]))
        .frame(width: 330, height: 330)
      Circle()
        .stroke(KelinColor.primaryTint.opacity(0.15), lineWidth: 0.6)
        .frame(width: 300, height: 300)

      ForEach(Array(glyphs.enumerated()), id: \.offset) { _, glyph in
        Text(glyph.text)
          .font(.system(size: 11, weight: .medium))
          .foregroundStyle(glyph.color)
          .opacity(0.55)
          .fixedSize()
          .position(x: glyph.point.x, y: glyph.point.y)
      }
    }
    .frame(width: canvas, height: canvas)
  }

  private var glyphs: [(text: String, color: Color, point: CGPoint)] {
    [
      (String(localized: "子 · 坎水"), KelinColor.accentCold.opacity(0.75), CGPoint(x: 170, y: 20)),
      (String(localized: "芒种"), KelinColor.primaryTint.opacity(0.7), CGPoint(x: 276, y: 64)),
      (String(localized: "酉 · 兑金"), KelinColor.accentWarm.opacity(0.75), CGPoint(x: 320, y: 170)),
      (String(localized: "白露"), KelinColor.accent.opacity(0.7), CGPoint(x: 276, y: 276)),
      (String(localized: "午 · 离火"), KelinColor.accentWarm.opacity(0.75), CGPoint(x: 170, y: 320)),
      (String(localized: "霜降"), KelinColor.accent.opacity(0.7), CGPoint(x: 64, y: 276)),
      (String(localized: "卯 · 震木"), KelinColor.success.opacity(0.75), CGPoint(x: 20, y: 170)),
      (String(localized: "谷雨"), KelinColor.primaryTint.opacity(0.7), CGPoint(x: 64, y: 64))
    ]
  }

  private var innerRing: some View {
    ZStack {
      Circle()
        .stroke(KelinColor.accent.opacity(0.18), lineWidth: 0.8)
        .frame(width: 252, height: 252)
      Circle()
        .stroke(KelinColor.accentWarm.opacity(0.18), style: StrokeStyle(lineWidth: 0.8, dash: [4, 8]))
        .frame(width: 212, height: 212)
      Circle()
        .stroke(KelinColor.accentCold.opacity(0.15), lineWidth: 0.6)
        .frame(width: 172, height: 172)
      Circle()
        .stroke(KelinColor.accent.opacity(0.22), lineWidth: 0.8)
        .frame(width: 80, height: 80)
        .position(x: 130, y: 44)
      Circle()
        .stroke(KelinColor.accentWarm.opacity(0.2), style: StrokeStyle(lineWidth: 0.6, dash: [2, 4]))
        .frame(width: 80, height: 80)
        .position(x: 130, y: 216)
      dot(KelinColor.accent.opacity(0.5), 5, CGPoint(x: 130, y: 24))
      dot(KelinColor.accentWarm.opacity(0.5), 5, CGPoint(x: 130, y: 236))
      dot(KelinColor.success.opacity(0.45), 4, CGPoint(x: 24, y: 130))
      dot(KelinColor.primaryTint.opacity(0.45), 4, CGPoint(x: 236, y: 130))
    }
    .frame(width: 260, height: 260)
  }

  private func dot(_ color: Color, _ diameter: CGFloat, _ point: CGPoint) -> some View {
    Circle()
      .fill(color)
      .frame(width: diameter, height: diameter)
      .position(point)
  }
}

private struct WizardPeachPulseDot: View {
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

#Preview("桃花等待") {
  WizardPeachWaitingView()
}
