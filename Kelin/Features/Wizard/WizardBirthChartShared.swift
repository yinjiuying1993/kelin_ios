import SwiftUI

enum WizardBirthChartVariant: Sendable {
    case peach
    case ziwei
}

enum WizardChartCalendarType: String, CaseIterable, Identifiable {
    case solar
    case lunar

    var id: String { rawValue }

    var title: String {
        switch self {
        case .solar:
            String(localized: "阳历")
        case .lunar:
            String(localized: "阴历")
        }
    }

    var symbolName: String {
        switch self {
        case .solar:
            "sun.max.fill"
        case .lunar:
            "moon.fill"
        }
    }
}

enum WizardChartGender: String, CaseIterable, Identifiable {
    case male
    case female

    var id: String { rawValue }

    var title: String {
        switch self {
        case .male:
            String(localized: "男")
        case .female:
            String(localized: "女")
        }
    }

    var shortTitle: String {
        title
    }
}

struct WizardShichen: Identifiable, Equatable {
    let id: String
    let name: String
    let branch: String
    let timeRange: String
    let poemNote: String

    static let all: [WizardShichen] = [
        WizardShichen(id: "zi", name: "子时", branch: "子", timeRange: "23:00–01:00", poemNote: "夜半三更"),
        WizardShichen(id: "chou", name: "丑时", branch: "丑", timeRange: "01:00–03:00", poemNote: "鸡鸣昧爽"),
        WizardShichen(id: "yin", name: "寅时", branch: "寅", timeRange: "03:00–05:00", poemNote: "平旦晨曦"),
        WizardShichen(id: "mao", name: "卯时", branch: "卯", timeRange: "05:00–07:00", poemNote: "日出破晓"),
        WizardShichen(id: "chen", name: "辰时", branch: "辰", timeRange: "07:00–09:00", poemNote: "食时早膳"),
        WizardShichen(id: "si", name: "巳时", branch: "巳", timeRange: "09:00–11:00", poemNote: "隅中日丽"),
        WizardShichen(id: "wu", name: "午时", branch: "午", timeRange: "11:00–13:00", poemNote: "日正中天"),
        WizardShichen(id: "wei", name: "未时", branch: "未", timeRange: "13:00–15:00", poemNote: "日昳过午"),
        WizardShichen(id: "shen", name: "申时", branch: "申", timeRange: "15:00–17:00", poemNote: "晡时晚照"),
        WizardShichen(id: "you", name: "酉时", branch: "酉", timeRange: "17:00–19:00", poemNote: "日入黄昏"),
        WizardShichen(id: "xu", name: "戌时", branch: "戌", timeRange: "19:00–21:00", poemNote: "黄昏掌灯"),
        WizardShichen(id: "hai", name: "亥时", branch: "亥", timeRange: "21:00–23:00", poemNote: "人定夜阑")
    ]

    var hour: Int {
        switch id {
        case "zi": 23
        case "chou": 1
        case "yin": 3
        case "mao": 5
        case "chen": 7
        case "si": 9
        case "wu": 11
        case "wei": 13
        case "shen": 15
        case "you": 17
        case "xu": 19
        case "hai": 21
        default: 12
        }
    }
}

struct WizardPeachArchive: Identifiable {
    let id: String
    let pillar: String
    let badge: String
    let gender: WizardChartGender
    let dateText: String
    let omenText: String
    let accentTone: Color
    let secondaryTone: Color
}

struct WizardZiweiArchive: Identifiable {
    let id: String
    let palaceLabel: String
    let starName: String
    let gender: WizardChartGender
    let dateText: String
    let detailText: String
    let accentTone: Color
}

struct WizardShichenPickerSheet: View {
    @Binding var selected: WizardShichen
    let onDismiss: () -> Void

    @State private var tempSelection: WizardShichen

    init(selected: Binding<WizardShichen>, onDismiss: @escaping () -> Void) {
        _selected = selected
        self.onDismiss = onDismiss
        _tempSelection = State(initialValue: selected.wrappedValue)
    }

    var body: some View {
        VStack(spacing: 0) {
            sheetHeader

            ScrollView {
                VStack(spacing: 6) {
                    ForEach(WizardShichen.all) { item in
                        let isSelected = tempSelection == item
                        Button {
                            tempSelection = item
                        } label: {
                            HStack(spacing: 12) {
                                Text(item.branch)
                                    .kelinFont(KelinTypography.secondary)
                                    .foregroundStyle(isSelected ? KelinColor.accent : KelinColor.textPrimary)
                                    .frame(width: 32, height: 32)
                                    .background(
                                        isSelected ? KelinColor.accent.opacity(0.2) : KelinColor.surfacePrimary,
                                        in: RoundedRectangle(cornerRadius: 8)
                                    )
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(isSelected ? KelinColor.accent.opacity(0.4) : Color.white.opacity(0.08), lineWidth: 1)
                                    }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.name)
                                        .font(.system(size: 15, weight: isSelected ? .semibold : .medium))
                                        .foregroundStyle(KelinColor.textPrimary)

                                    Text("\(item.timeRange) · \(item.poemNote)")
                                        .kelinFont(KelinTypography.label)
                                        .foregroundStyle(KelinColor.textSecondary)
                                }

                                Spacer(minLength: 8)

                                if isSelected {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(KelinColor.accent)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(
                                isSelected ? KelinColor.accentSurface.opacity(0.8) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                            .overlay {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(KelinColor.accent.opacity(0.4), lineWidth: 1)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KelinColor.surfaceSecondary.opacity(0.98))
    }

    private var sheetHeader: some View {
        HStack {
            Button(String(localized: "取消")) {
                onDismiss()
            }
            .kelinFont(KelinTypography.secondary)
            .foregroundStyle(KelinColor.textSecondary)

            Spacer(minLength: 8)

            VStack(spacing: 2) {
                Text(String(localized: "选择出生时辰"))
                    .kelinFont(KelinTypography.cardTitle)
                    .foregroundStyle(KelinColor.textPrimary)
                Text(String(localized: "中国传统十二时辰制"))
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(KelinColor.textSecondary)
            }

            Spacer(minLength: 8)

            Button(String(localized: "确定")) {
                selected = tempSelection
                onDismiss()
            }
            .kelinFont(KelinTypography.secondary)
            .foregroundStyle(KelinColor.accent)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 12)
        .wizardBorder(width: 1, edges: [.bottom], color: Color.white.opacity(0.06))
    }
}

struct WizardMiniToggleStyle: ToggleStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(configuration.isOn ? tint : Color.white.opacity(0.12))
                .frame(width: 32, height: 18)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle()
                        .fill(Color.white)
                        .padding(2)
                }
                .animation(.easeInOut(duration: 0.18), value: configuration.isOn)
        }
        .buttonStyle(.plain)
    }
}

struct WizardEmptyArchive: View {
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                KelinColor.accent.opacity(0.22),
                                KelinColor.accent.opacity(0.04)
                            ],
                            center: .center,
                            startRadius: 4,
                            endRadius: 32
                        )
                    )
                    .frame(width: 64, height: 64)
                Circle()
                    .stroke(KelinColor.accent.opacity(0.28), lineWidth: 1)
                    .frame(width: 64, height: 64)
                WizardEmptyArchiveMark()
                    .stroke(
                        KelinColor.accentWarm,
                        style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round)
                    )
                    .frame(width: 28, height: 28)
                WizardEmptySpark()
                    .fill(KelinColor.accentWarm.opacity(0.9))
                    .frame(width: 8, height: 8)
                    .offset(x: 16, y: -16)
            }

            Text(String(localized: "还没有记录"))
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
    }
}

private struct WizardEmptyArchiveMark: Shape {
    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        var path = Path()
        path.addRoundedRect(
            in: CGRect(x: width * 0.16, y: height * 0.18, width: width * 0.68, height: height * 0.64),
            cornerSize: CGSize(width: width * 0.1, height: width * 0.1)
        )
        path.move(to: CGPoint(x: width * 0.32, y: height * 0.42))
        path.addLine(to: CGPoint(x: width * 0.68, y: height * 0.42))
        path.move(to: CGPoint(x: width * 0.32, y: height * 0.58))
        path.addLine(to: CGPoint(x: width * 0.54, y: height * 0.58))
        return path
    }
}

private struct WizardEmptySpark: Shape {
    func path(in rect: CGRect) -> Path {
        let midX = rect.midX
        let midY = rect.midY
        var path = Path()
        path.move(to: CGPoint(x: midX, y: rect.minY))
        path.addLine(to: CGPoint(x: midX + rect.width * 0.16, y: midY - rect.height * 0.16))
        path.addLine(to: CGPoint(x: rect.maxX, y: midY))
        path.addLine(to: CGPoint(x: midX + rect.width * 0.16, y: midY + rect.height * 0.16))
        path.addLine(to: CGPoint(x: midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: midX - rect.width * 0.16, y: midY + rect.height * 0.16))
        path.addLine(to: CGPoint(x: rect.minX, y: midY))
        path.addLine(to: CGPoint(x: midX - rect.width * 0.16, y: midY - rect.height * 0.16))
        path.closeSubpath()
        return path
    }
}

struct WizardFormPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension Color {
    init(wizardHex: UInt32) {
        self.init(
            red: Double((wizardHex >> 16) & 0xFF) / 255,
            green: Double((wizardHex >> 8) & 0xFF) / 255,
            blue: Double(wizardHex & 0xFF) / 255
        )
    }
}

extension View {
    func wizardBorder(width: CGFloat, edges: [Edge], color: Color) -> some View {
        overlay(
            ForEach(edges, id: \.self) { edge in
                switch edge {
                case .top:
                    color.frame(height: width)
                        .frame(maxHeight: .infinity, alignment: .top)
                case .bottom:
                    color.frame(height: width)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                case .leading:
                    color.frame(width: width)
                        .frame(maxWidth: .infinity, alignment: .leading)
                case .trailing:
                    color.frame(width: width)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
        )
    }
}