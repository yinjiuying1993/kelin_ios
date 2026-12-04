import SwiftUI

struct WizardView: View {
    let hasSpirit: Bool
    let onRoom: () -> Void
    let onCraft: () -> Void
    let onAsk: () -> Void
    var onPeach: () -> Void = {}
    var onZiwei: () -> Void = {}
    var onDivination: () -> Void = {}
    var onTarot: () -> Void = {}

    var body: some View {
        VStack(spacing: 0) {
            Text(String(localized: "巫师"))
                .kelinFont(KelinTypography.pageTitle)
                .foregroundStyle(KelinColor.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .accessibilityAddTraits(.isHeader)

            ScrollView {
                VStack(spacing: 16) {
                    if !hasSpirit {
                        Text(String(localized: "还没有精灵"))
                            .kelinFont(KelinTypography.secondary)
                            .foregroundStyle(KelinColor.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    ForEach(WizardEntry.all) { entry in
                        WizardEntryCard(
                            entry: entry,
                            isEnabled: hasSpirit,
                            action: {
                                switch entry.id {
                                case "peach":
                                    onPeach()
                                case "ziwei":
                                    onZiwei()
                                case "divination":
                                    onDivination()
                                case "tarot":
                                    onTarot()
                                default:
                                    break
                                }
                            }
                        )
                    }

                    WizardMottoCard()
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, 12)
                .padding(.bottom, 8)
            }

            RoomDockView(
                primaryAction: .chat,
                selection: .wizard,
                chrome: .tabBar,
                onPrimary: onRoom,
                onCraft: onCraft,
                onAsk: onAsk,
                onWizard: {}
            )
            .padding(.horizontal, KelinSpacing.pageHorizontal)
            .padding(.bottom, KelinSpacing.standard)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KelinColor.backgroundBase)
    }
}

private struct WizardEntry: Identifiable {
    let id: String
    let title: String
    let badge: String
    let subtitle: String
    let tags: [String]
    let watermark: String
    let glyph: WizardGlyph
    let tint: Color
    let cornerRadius: CGFloat
    let minHeight: CGFloat
    let borderOpacity: Double
    let tagGap: CGFloat
    let tagPadding: CGFloat

    static let all: [WizardEntry] = [
        WizardEntry(
            id: "peach",
            title: String(localized: "桃花"),
            badge: String(localized: "四柱推演"),
            subtitle: String(localized: "八字 · 姻缘、财运、事业"),
            tags: [
                String(localized: "八字纳音"),
                String(localized: "正缘合意"),
                String(localized: "流年大运")
            ],
            watermark: "桃",
            glyph: .lotus,
            tint: KelinColor.accentWarm,
            cornerRadius: 22,
            minHeight: 148,
            borderOpacity: 0.25,
            tagGap: 16,
            tagPadding: 16
        ),
        WizardEntry(
            id: "ziwei",
            title: String(localized: "紫微"),
            badge: String(localized: "斗数排盘"),
            subtitle: String(localized: "紫微斗数 · 婚姻、事业、财运"),
            tags: [
                String(localized: "命盘十二宫"),
                String(localized: "星曜吉凶"),
                String(localized: "十年大运")
            ],
            watermark: "星",
            glyph: .star,
            tint: KelinColor.accent,
            cornerRadius: 20,
            minHeight: 132,
            borderOpacity: 0.30,
            tagGap: 12,
            tagPadding: 14
        ),
        WizardEntry(
            id: "divination",
            title: String(localized: "求签"),
            badge: String(localized: "周易象数"),
            subtitle: String(localized: "两个数字 · 问一件事"),
            tags: [
                String(localized: "数字起卦"),
                String(localized: "六爻灵断"),
                String(localized: "一事一问")
            ],
            watermark: "卦",
            glyph: .frames,
            tint: Color(wizardHex: 0x2DD4BF),
            cornerRadius: 22,
            minHeight: 148,
            borderOpacity: 0.25,
            tagGap: 16,
            tagPadding: 16
        ),
        WizardEntry(
            id: "tarot",
            title: String(localized: "塔罗"),
            badge: String(localized: "时空三阵"),
            subtitle: String(localized: "三张牌 · 问一件事"),
            tags: [
                String(localized: "过去·现在·未来"),
                String(localized: "正逆解义"),
                String(localized: "牌象启示")
            ],
            watermark: "塔",
            glyph: .cards,
            tint: Color(wizardHex: 0x38BDF8),
            cornerRadius: 22,
            minHeight: 148,
            borderOpacity: 0.25,
            tagGap: 16,
            tagPadding: 16
        )
    ]
}

private struct WizardEntryCard: View {
    let entry: WizardEntry
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            card
        }
        .buttonStyle(WizardPressStyle())
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
        .accessibilityLabel("\(entry.title)，\(entry.subtitle)")
        .accessibilityIdentifier("wizard.entry.\(entry.id)")
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 14) {
                icon
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(entry.title)
                            .kelinFont(KelinTypography.pageTitle)
                            .foregroundStyle(KelinColor.textPrimary)
                            .tracking(0.5)
                            .lineSpacing(6)
                        Text(entry.badge)
                            .kelinFont(KelinTypography.label)
                            .foregroundStyle(entry.tint)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(entry.tint.opacity(0.15), in: Capsule())
                            .overlay {
                                Capsule().stroke(entry.tint.opacity(0.3), lineWidth: 1)
                            }
                    }
                    Text(entry.subtitle)
                        .kelinFont(KelinTypography.secondary)
                        .foregroundStyle(KelinColor.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Image(systemName: "arrow.right")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
                    .frame(width: 36, height: 36)
                    .background(KelinColor.surfaceSecondary.opacity(0.9), in: Circle())
                    .overlay {
                        Circle().stroke(Color.white.opacity(0.1), lineWidth: 1)
                    }
            }

            VStack(alignment: .leading, spacing: 0) {
                Rectangle()
                    .fill(Color.white.opacity(0.05))
                    .frame(height: 1)
                HStack(spacing: 8) {
                    ForEach(entry.tags, id: \.self) { tag in
                        Text(tag)
                            .kelinFont(KelinTypography.label)
                            .foregroundStyle(KelinColor.textSecondary)
                            .lineLimit(1)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(KelinColor.surfaceSecondary.opacity(0.8), in: Capsule())
                            .overlay {
                                Capsule().stroke(Color.white.opacity(0.05), lineWidth: 1)
                            }
                    }
                }
                .padding(.top, entry.tagPadding)
            }
            .padding(.top, entry.tagGap)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: entry.minHeight, alignment: .top)
        .background {
            ZStack(alignment: .bottomTrailing) {
                LinearGradient(
                    colors: [Color(wizardHex: 0x181D2A), Color(wizardHex: 0x141724)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Circle()
                    .fill(entry.tint.opacity(0.15))
                    .frame(width: 176, height: 176)
                    .blur(radius: 40)
                    .offset(x: 32, y: 32)
                Text(entry.watermark)
                    .font(.system(size: 108, weight: .regular, design: .serif))
                    .foregroundStyle(entry.tint.opacity(0.05))
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.trailing, 12)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: entry.cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: entry.cornerRadius, style: .continuous)
                .stroke(entry.tint.opacity(entry.borderOpacity), lineWidth: 1)
        }
    }

    private var icon: some View {
        WizardGlyphView(glyph: entry.glyph)
            .foregroundStyle(entry.tint)
            .frame(width: 52, height: 52)
            .background {
                LinearGradient(
                    colors: [entry.tint.opacity(0.3), entry.tint.opacity(0.1)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(entry.tint.opacity(0.35), lineWidth: 1)
            }
            .shadow(color: entry.tint.opacity(0.2), radius: 12, y: 2)
    }
}

private struct WizardMottoCard: View {
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            WizardGlyphView(glyph: .flare)
                .foregroundStyle(KelinColor.accentWarm)
                .frame(width: 20, height: 20)
                .padding(.top, 2)
                .frame(width: 40, height: 40)
                .background {
                    LinearGradient(
                        colors: [
                            KelinColor.accentWarm.opacity(0.2),
                            KelinColor.surfaceSecondary.opacity(0.9),
                            KelinColor.accent.opacity(0.2)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(KelinColor.accentWarm.opacity(0.3), lineWidth: 1)
                }

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center, spacing: 8) {
                    Text(String(localized: "卦随心转 · 象自意生"))
                        .kelinFont(KelinTypography.secondary)
                        .foregroundStyle(KelinColor.textPrimary)
                        .tracking(0.4)
                    Spacer(minLength: 8)
                    Text(String(localized: "心法要义"))
                        .kelinFont(KelinTypography.label)
                        .foregroundStyle(KelinColor.accentWarm)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(KelinColor.accentWarm.opacity(0.1), in: Capsule())
                        .overlay {
                            Capsule().stroke(KelinColor.accentWarm.opacity(0.3), lineWidth: 1)
                        }
                }

                Text(String(localized: "凡问事者，心诚则灵；数由念起，象随理动。心有所动，方起卦意；一念不妄，万相皆明。"))
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(KelinColor.textSecondary)
                    .lineSpacing(8)
                    .tracking(0.4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(20)
        .background {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(wizardHex: 0x191C28),
                        Color(wizardHex: 0x141620),
                        Color(wizardHex: 0x111219)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                Circle()
                    .fill(KelinColor.accentWarm.opacity(0.1))
                    .frame(width: 128, height: 128)
                    .blur(radius: 24)
                    .offset(x: -140, y: -40)
                Circle()
                    .fill(KelinColor.accent.opacity(0.1))
                    .frame(width: 144, height: 144)
                    .blur(radius: 24)
                    .offset(x: 150, y: 50)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(alignment: .top) {
            LinearGradient(
                colors: [.clear, KelinColor.accentWarm.opacity(0.35), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 1)
            .padding(.horizontal, 32)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(KelinColor.accent.opacity(0.2), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.45), radius: 10, y: 4)
        .padding(.top, 8)
        .accessibilityElement(children: .combine)
    }
}

private enum WizardGlyph {
    case lotus
    case star
    case frames
    case cards
    case flare

    var symbolName: String {
        switch self {
        case .lotus:
            "camera.macro"
        case .star:
            "star.fill"
        case .frames:
            "rectangle.on.rectangle"
        case .cards:
            "rectangle.portrait.on.rectangle.portrait.angled"
        case .flare:
            "sparkle"
        }
    }

    var pointSize: CGFloat {
        switch self {
        case .flare:
            20
        default:
            28
        }
    }
}

private struct WizardGlyphView: View {
    let glyph: WizardGlyph

    var body: some View {
        Image(systemName: glyph.symbolName)
            .font(.system(size: glyph.pointSize, weight: .semibold))
    }
}

private struct WizardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.2), value: configuration.isPressed)
    }
}

#Preview("巫师") {
    WizardView(hasSpirit: true, onRoom: {}, onCraft: {}, onAsk: {})
}

#Preview("还没有精灵") {
    WizardView(hasSpirit: false, onRoom: {}, onCraft: {}, onAsk: {})
}
