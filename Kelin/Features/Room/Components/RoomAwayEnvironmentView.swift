import SwiftUI

/// 串门访友态场景（S01 房间 - 串门去了）。
///
/// 严格还原设计稿与视觉规范：
/// - 左侧：拱窗与夜空丘陵虚线、月牙、微光星点；窗台搁板与「旧铜烛芯」残火温光。
/// - 右侧：门扉微敞，夜风流光与飞散光尘，斜向地面发散的淡蓝紫光锥。
/// - 地面：常卧处温存「灵宿温存未散」与紫色渐变小脚印（4 步足迹延伸向门扉）。
/// - 下方：折叠字条卡片（折角、标题、诗意正文、附着一缕微弱的心绪、轻触展读）。
/// - 底部动作：「唤它回来」与带罗盘图标的「去看行程」并排。
struct RoomAwayEnvironmentView: View {
    let scene: RoomSceneModel
    let spiritName: String
    let canvasSize: CGSize
    var onPaperNoteTap: (() -> Void)?
    var onTripTap: (() -> Void)?
    var showsRecallButton = true
    var isRecalling = false
    var onRecall: () -> Void = {}

    @State private var breezePhase: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            // 场景上方氛围区（窗、门、脚印与温存）
            atmosphereArea
                .frame(maxWidth: KelinLayout.standardContentWidth)
                .frame(height: min(370, max(280, canvasSize.height - 210)))
                .padding(.top, 4)

            Spacer(minLength: 4)

            // 下方：折叠字条卡片、唤它回来与去看行程
            VStack(spacing: 10) {
                paperNoteCard
                awayActions
            }
            .padding(.horizontal, KelinSpacing.compact)
            .padding(.bottom, 6)
        }
        .frame(width: canvasSize.width, height: canvasSize.height)
        .contentShape(Rectangle())
        .onAppear {
            withAnimation(.linear(duration: 7).repeatForever(autoreverses: true)) {
                breezePhase = 1
            }
        }
    }

    // MARK: - 场景氛围区

    private var atmosphereArea: some View {
        ZStack(alignment: .topLeading) {
            // 左侧：拱窗与旧铜烛芯搁板
            archedWindowAndShelf
                .offset(x: 2, y: 4)

            // 右侧：微敞的门扉与夜风流光
            doorwayAndBreeze
                .frame(maxWidth: .infinity, alignment: .trailing)
                .offset(y: 0)

            // 底部：灵宿温存与紫色小脚印
            footprintsAndResidue
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
    }

    // MARK: - 左侧：拱窗 & 窗台搁板

    private var archedWindowAndShelf: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 拱窗
            ZStack {
                // 窗内夜空渐变底色
                UnevenRoundedRectangle(
                    topLeadingRadius: 69,
                    bottomLeadingRadius: 6,
                    bottomTrailingRadius: 6,
                    topTrailingRadius: 69,
                    style: .continuous
                )
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: 0x131929),
                            Color(hex: 0x0F1422),
                            Color(hex: 0x181E2F)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay {
                    // 顶部微弱冷蓝辐射光晕
                    RadialGradient(
                        colors: [KelinColor.accentCold.opacity(0.25), .clear],
                        center: .top,
                        startRadius: 0,
                        endRadius: 90
                    )
                    .clipShape(
                        UnevenRoundedRectangle(
                            topLeadingRadius: 69,
                            bottomLeadingRadius: 6,
                            bottomTrailingRadius: 6,
                            topTrailingRadius: 69,
                            style: .continuous
                        )
                    )
                }

                // 窗内夜空丘陵、虚线与星月
                WindowNightSkyCanvas()

                // 底部窗台反光渐变
                VStack {
                    Spacer()
                    LinearGradient(
                        colors: [.clear, KelinColor.surfacePrimary.opacity(0.95)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 40)
                }
                .clipShape(
                    UnevenRoundedRectangle(
                        topLeadingRadius: 69,
                        bottomLeadingRadius: 6,
                        bottomTrailingRadius: 6,
                        topTrailingRadius: 69,
                        style: .continuous
                    )
                )

                // 窗框外描边
                UnevenRoundedRectangle(
                    topLeadingRadius: 69,
                    bottomLeadingRadius: 6,
                    bottomTrailingRadius: 6,
                    topTrailingRadius: 69,
                    style: .continuous
                )
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
            }
            .frame(width: 138, height: 210)
            .shadow(color: .black.opacity(0.35), radius: 8, y: 4)

            // 窗台与搁板
            HStack(spacing: 0) {
                // 旧铜烛芯胶囊
                HStack(spacing: 4) {
                    Image(systemName: "sun.max.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(KelinColor.accentWarm)
                    Text(String(localized: "旧铜烛芯"))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(KelinColor.accentWarm.opacity(0.9))
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.black.opacity(0.45))
                .clipShape(Capsule())
                .overlay {
                    Capsule().stroke(KelinColor.accentWarm.opacity(0.28), lineWidth: 1)
                }

                Spacer()

                // 烛火残存温光
                Circle()
                    .fill(KelinColor.accentWarm.opacity(0.65))
                    .frame(width: 5, height: 5)
                    .blur(radius: 1)
            }
            .padding(.horizontal, 8)
            .frame(width: 148, height: 28)
            .background(
                LinearGradient(
                    colors: [
                        Color(hex: 0x202638),
                        Color(hex: 0x283046),
                        Color(hex: 0x1D2232)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(Color.white.opacity(0.15))
                    .frame(height: 1)
            }
            .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
            .offset(y: -4)

            // 搁板下方木质托架线
            Capsule()
                .fill(Color.white.opacity(0.06))
                .frame(width: 120, height: 3)
                .padding(.leading, 4)
                .padding(.top, 2)
        }
        .frame(width: 152)
    }

    // MARK: - 右侧：微敞的门扉 & 夜风流光

    private var doorwayAndBreeze: some View {
        ZStack(alignment: .topTrailing) {
            // 投射向地面的柔和扇形光锥
            LinearGradient(
                colors: [
                    KelinColor.accent.opacity(0.22),
                    KelinColor.accentCold.opacity(0.10),
                    .clear
                ],
                startPoint: .topTrailing,
                endPoint: .bottomLeading
            )
            .frame(width: 160, height: 280)
            .blur(radius: 18)
            .offset(x: -8, y: 16)
            .allowsHitTesting(false)

            // 高拱门门框
            VStack(alignment: .trailing, spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    // 门内渐变深色底
                    UnevenRoundedRectangle(
                        topLeadingRadius: 36,
                        bottomLeadingRadius: 0,
                        bottomTrailingRadius: 0,
                        topTrailingRadius: 0,
                        style: .continuous
                    )
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: 0x1B2133),
                                Color(hex: 0x121624),
                                Color(hex: 0x0D101A)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(alignment: .topTrailing) {
                        LinearGradient(
                            colors: [KelinColor.accent.opacity(0.16), .clear],
                            startPoint: .trailing,
                            endPoint: .leading
                        )
                    }

                    // 门内夜风流光与微尘
                    DoorwayBreezeCanvas()

                    // 右上角“门扉微敞”小胶囊
                    HStack(spacing: 4) {
                        Circle()
                            .fill(KelinColor.accent.opacity(0.75))
                            .frame(width: 5, height: 5)
                        Text(String(localized: "门扉微敞"))
                            .font(.system(size: 10, weight: .regular))
                            .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.black.opacity(0.42))
                    .clipShape(Capsule())
                    .overlay {
                        Capsule().stroke(Color.white.opacity(0.06), lineWidth: 1)
                    }
                    .padding(.top, 10)
                    .padding(.trailing, 10)

                    // 门框描边（左边与上边）
                    UnevenRoundedRectangle(
                        topLeadingRadius: 36,
                        bottomLeadingRadius: 0,
                        bottomTrailingRadius: 0,
                        topTrailingRadius: 0,
                        style: .continuous
                    )
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
                }
                .frame(width: 116, height: 280)

                // 门框底座线条
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(Color(hex: 0x22293D))
                    .frame(width: 124, height: 5)
                    .overlay(alignment: .top) {
                        Rectangle().fill(Color.white.opacity(0.12)).frame(height: 1)
                    }
                    .padding(.top, 2)
            }
        }
        .frame(width: 160, height: 320)
    }

    // MARK: - 地面：温存未散 & 紫色小脚印

    private var footprintsAndResidue: some View {
        ZStack(alignment: .bottom) {
            // 常卧处的微弱温存光晕与标签
            VStack(spacing: 4) {
                // 浮标
                HStack(spacing: 5) {
                    Text(String(localized: "灵宿温存未散"))
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.55))
                        .tracking(1.2)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(KelinColor.surfaceSecondary.opacity(0.35))
                .clipShape(Capsule())
                .overlay {
                    Capsule().stroke(Color.white.opacity(0.06), lineWidth: 1)
                }
                .background {
                    // 温存紫晕
                    Ellipse()
                        .fill(KelinColor.accentSurface.opacity(0.35))
                        .frame(width: 140, height: 42)
                        .blur(radius: 16)
                }
            }
            .offset(x: -30, y: -90)

            // 4 步通向门扉的微光脚印
            FootprintsPathCanvas()
                .frame(width: 353, height: 140)
                .offset(y: -10)
        }
        .frame(height: 140)
        .allowsHitTesting(false)
    }

    // MARK: - 下方：折叠字条卡片

    private var paperNoteCard: some View {
        Button(action: { onPaperNoteTap?() }) {
            ZStack(alignment: .topTrailing) {
                VStack(alignment: .leading, spacing: 7) {
                    // 头部：图标 + [精灵名]留下的折叠字条 + 刚刚留
                    HStack(alignment: .center, spacing: 6) {
                        Circle()
                            .fill(KelinColor.accentSurface.opacity(0.95))
                            .frame(width: 20, height: 20)
                            .overlay {
                                Image(systemName: "note.text")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(KelinColor.accentWarm)
                            }

                        Text(String(localized: "\(spiritName)留下的折叠字条"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(KelinColor.textSecondary)

                        Spacer()

                        Text(String(localized: "刚刚留"))
                            .font(.system(size: 10, weight: .regular))
                            .foregroundStyle(KelinColor.accentWarm.opacity(0.85))
                            .padding(.trailing, 16)
                    }
                    .padding(.bottom, 2)
                    .overlay(alignment: .bottom) {
                        Rectangle()
                            .fill(Color.white.opacity(0.06))
                            .frame(height: 1)
                    }

                    // 正文诗意留言
                    Text(noteContentText)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(KelinColor.textPrimary.opacity(0.96))
                        .lineSpacing(4)
                        .padding(.vertical, 2)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    // 底部：附着一缕微弱的心绪 + 轻触展读 >
                    HStack(spacing: 4) {
                        Circle()
                            .fill(KelinColor.accentCold)
                            .frame(width: 4, height: 4)
                        Text(String(localized: "附着一缕微弱的心绪"))
                            .font(.system(size: 10, weight: .regular))
                            .foregroundStyle(KelinColor.textSecondary.opacity(0.65))

                        Spacer()

                        HStack(spacing: 2) {
                            Text(String(localized: "轻触展读"))
                            Image(systemName: "chevron.right")
                                .font(.system(size: 9, weight: .semibold))
                        }
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(KelinColor.accent.opacity(0.75))
                    }
                    .padding(.top, 2)
                }
                .padding(14)
                .background(
                    LinearGradient(
                        colors: [
                            Color(hex: 0x1E2435).opacity(0.95),
                            Color(hex: 0x161A27).opacity(0.95)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.45), radius: 16, y: 8)

                // 右上角精致折角效果（Paper fold corner）
                PaperFoldCorner()
            }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: KelinLayout.standardContentWidth)
        .accessibilityLabel(String(localized: "\(spiritName)留下的折叠字条：\(noteContentText)"))
        .accessibilityHint(String(localized: "轻触展读字条"))
    }

    private var noteContentText: String {
        if let title = scene.letter?.displayTitle, !title.isEmpty, title != "有客来过" {
            return "“\(title)”"
        }
        return String(localized: "“去看看守灯的那只，天亮前回来。”")
    }

    // MARK: - 唤它回来 / 去看行程

    private var awayActions: some View {
        VStack(spacing: 8) {
            if isRecalling {
                HStack(spacing: 8) {
                    Circle()
                        .fill(KelinColor.accentWarm)
                        .frame(width: 6, height: 6)
                    Text(String(localized: "呼唤已向朋友家传出，它正整理行囊准备动身…"))
                        .font(.system(size: 11))
                        .foregroundStyle(KelinColor.textSecondary)
                        .lineLimit(2)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(KelinColor.surfacePrimary.opacity(0.9))
                .clipShape(Capsule())
                .overlay {
                    Capsule().stroke(Color.white.opacity(0.1), lineWidth: 1)
                }
            }

            HStack(spacing: 12) {
                if showsRecallButton {
                    recallButton
                }
                tripActionButton
            }
        }
        .frame(maxWidth: KelinLayout.standardContentWidth)
    }

    private var recallButton: some View {
        Button(action: onRecall) {
            HStack(spacing: 6) {
                Image(systemName: "bell.badge")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isRecalling ? KelinColor.accent : KelinColor.textSecondary)
                Text(isRecalling ? String(localized: "呼唤已传出…") : String(localized: "唤它回来"))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(isRecalling ? KelinColor.accent : KelinColor.textSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 38)
            .background(isRecalling ? KelinColor.accentSurface.opacity(0.3) : KelinColor.surfacePrimary.opacity(0.7))
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous)
                    .stroke(isRecalling ? KelinColor.accent.opacity(0.4) : Color.white.opacity(0.1), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .disabled(isRecalling)
        .accessibilityLabel(String(localized: "唤它回来"))
    }

    private var tripActionButton: some View {
        Button(action: { onTripTap?() }) {
            HStack(spacing: 6) {
                Image(systemName: "safari")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(KelinColor.accent)

                Text(String(localized: "去看行程"))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(KelinColor.textPrimary)

                Circle()
                    .fill(KelinColor.accentCold)
                    .frame(width: 5, height: 5)
                    .shadow(color: KelinColor.accentCold, radius: 4)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 38)
            .background(KelinColor.surfacePrimary.opacity(0.85))
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous)
                    .stroke(KelinColor.accent.opacity(0.4), lineWidth: 1)
            }
            .shadow(color: KelinColor.accent.opacity(0.18), radius: 10, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(String(localized: "去看行程"))
        .accessibilityHint(String(localized: "打开好友足迹与行程"))
    }
}

// MARK: - 辅助绘制画板

/// 窗内丘陵、虚线与星月
private struct WindowNightSkyCanvas: View {
    var body: some View {
        Canvas { context, size in
            // 夜晚丘陵轮廓
            var hill = Path()
            hill.move(to: CGPoint(x: -10, y: 130))
            hill.addQuadCurve(to: CGPoint(x: 70, y: 125), control: CGPoint(x: 30, y: 110))
            hill.addQuadCurve(to: CGPoint(x: 150, y: 118), control: CGPoint(x: 110, y: 140))
            hill.addLine(to: CGPoint(x: 150, y: size.height))
            hill.addLine(to: CGPoint(x: -10, y: size.height))
            hill.closeSubpath()
            context.fill(hill, with: .color(Color(hex: 0x0B0E17).opacity(0.9)))

            // 虚线弧线
            var dashLine = Path()
            dashLine.move(to: CGPoint(x: 15, y: 80))
            dashLine.addQuadCurve(to: CGPoint(x: 95, y: 75), control: CGPoint(x: 55, y: 95))
            dashLine.addQuadCurve(to: CGPoint(x: 145, y: 85), control: CGPoint(x: 120, y: 65))
            context.stroke(
                dashLine,
                with: .color(KelinColor.accentCold.opacity(0.6)),
                style: StrokeStyle(lineWidth: 0.8, dash: [3, 4])
            )

            // 月牙
            let moonOuter = CGRect(x: 93, y: 33, width: 18, height: 18)
            let moonInner = CGRect(x: 96, y: 31, width: 16, height: 16)
            context.fill(Path(ellipseIn: moonOuter), with: .color(KelinColor.accentCold.opacity(0.2)))
            context.fill(Path(ellipseIn: moonInner), with: .color(Color(hex: 0x131929)))

            // 微弱星点
            let stars: [(CGPoint, CGFloat, Color)] = [
                (CGPoint(x: 34, y: 48), 1.0, Color(hex: 0xC7BFFF).opacity(0.7)),
                (CGPoint(x: 78, y: 32), 1.2, KelinColor.accentCold.opacity(0.85)),
                (CGPoint(x: 52, y: 85), 0.8, Color.white.opacity(0.5)),
                (CGPoint(x: 118, y: 98), 1.0, Color(hex: 0xC7BFFF).opacity(0.6))
            ]
            for (pt, r, col) in stars {
                context.fill(
                    Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)),
                    with: .color(col)
                )
            }
        }
        .allowsHitTesting(false)
    }
}

/// 门内微风流光与微尘
private struct DoorwayBreezeCanvas: View {
    var body: some View {
        Canvas { context, _ in
            // 流光弧线 1
            var flow1 = Path()
            flow1.move(to: CGPoint(x: 10, y: 85))
            flow1.addQuadCurve(to: CGPoint(x: 110, y: 80), control: CGPoint(x: 50, y: 110))
            context.stroke(
                flow1,
                with: .color(KelinColor.accentCold.opacity(0.6)),
                style: StrokeStyle(lineWidth: 1.0, lineCap: .round, dash: [3, 5])
            )

            // 流光弧线 2
            var flow2 = Path()
            flow2.move(to: CGPoint(x: -10, y: 145))
            flow2.addQuadCurve(to: CGPoint(x: 115, y: 135), control: CGPoint(x: 40, y: 170))
            context.stroke(
                flow2,
                with: .color(KelinColor.accent.opacity(0.55)),
                style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [4, 6])
            )

            // 微光光尘
            let dusts: [(CGPoint, CGFloat, Color)] = [
                (CGPoint(x: 35, y: 115), 1.5, KelinColor.accentCold.opacity(0.7)),
                (CGPoint(x: 70, y: 95), 2.0, Color(hex: 0xC7BFFF).opacity(0.75)),
                (CGPoint(x: 85, y: 165), 1.0, KelinColor.accent.opacity(0.55))
            ]
            for (pt, r, col) in dusts {
                context.fill(
                    Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)),
                    with: .color(col)
                )
            }
        }
        .allowsHitTesting(false)
    }
}

/// 紫色渐变小脚印（4 步足迹）
private struct FootprintsPathCanvas: View {
    var body: some View {
        Canvas { context, _ in
            // 4 步足迹参数：(中心坐标, 旋转角度, 主色, 透明度)
            let steps: [(CGPoint, Angle, Color, Double)] = [
                (CGPoint(x: 140, y: 95), .degrees(22), Color(hex: 0xC7BFFF), 0.35),
                (CGPoint(x: 180, y: 78), .degrees(35), Color(hex: 0x8C7CFF), 0.45),
                (CGPoint(x: 225, y: 62), .degrees(42), Color(hex: 0x8C7CFF), 0.58),
                (CGPoint(x: 270, y: 46), .degrees(50), Color(hex: 0x73B8D4), 0.72)
            ]

            for (center, angle, color, opacity) in steps {
                var local = context
                local.translateBy(x: center.x, y: center.y)
                local.rotate(by: angle)

                // 掌心肉垫椭圆
                let pad = Path(ellipseIn: CGRect(x: -3.5, y: -6, width: 7, height: 12))
                local.fill(pad, with: .color(color.opacity(opacity)))

                // 三枚小脚趾
                let toeL = Path(ellipseIn: CGRect(x: -5.5, y: -6.5, width: 3, height: 4.4))
                let toeM = Path(ellipseIn: CGRect(x: -1.5, y: -9.5, width: 3, height: 4.8))
                let toeR = Path(ellipseIn: CGRect(x: 2.5, y: -7.5, width: 3, height: 4.4))
                local.fill(toeL, with: .color(color.opacity(opacity)))
                local.fill(toeM, with: .color(color.opacity(opacity)))
                local.fill(toeR, with: .color(color.opacity(opacity)))
            }
        }
        .allowsHitTesting(false)
    }
}

/// 右上角精致折角效果
private struct PaperFoldCorner: View {
    var body: some View {
        ZStack {
            // 折叠角三角形
            Path { path in
                path.move(to: CGPoint(x: 20, y: 0))
                path.addLine(to: CGPoint(x: 20, y: 20))
                path.addLine(to: CGPoint(x: 0, y: 0))
                path.closeSubpath()
            }
            .fill(KelinColor.accentSurface)
            .overlay {
                Path { path in
                    path.move(to: CGPoint(x: 0, y: 0))
                    path.addLine(to: CGPoint(x: 20, y: 20))
                }
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
            }
        }
        .frame(width: 20, height: 20)
        .clipShape(
            UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: KelinRadius.standard,
                style: .continuous
            )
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
