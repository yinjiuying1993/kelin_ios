import SwiftUI
import UIKit

struct AskSpiritDetailView: View {
    let profile: AskSpiritProfile
    var showsChatButton = false
    let onBack: () -> Void
    var onChat: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var corePulse = false
    @State private var avatarImage: UIImage?

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: 0) {
                    heroSection
                    skillsSection
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.bottom, KelinSpacing.section)
            }
            .scrollIndicators(.hidden)
            .scrollContentBackground(.hidden)
        }
        .background(KelinColor.backgroundBase)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                corePulse = true
            }
        }
    }

    private var header: some View {
        ZStack {
            Text(String(localized: "精灵详情"))
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)

            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.backward")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "返回"))

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: 56)
        .background(KelinColor.backgroundBase.opacity(0.85))
        .shadow(color: .black.opacity(0.25), radius: 8, y: 1)
    }

    private var heroSection: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle()
                    .fill(KelinColor.accent.opacity(0.15))
                    .frame(width: 192, height: 192)
                    .blur(radius: 48)
                Circle()
                    .fill(KelinColor.accentSurface.opacity(0.6))
                    .frame(width: 112, height: 112)
                    .blur(radius: 24)

                spiritSeedVisual
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 12)
            .padding(.bottom, 24)

            VStack(spacing: 4) {
                HStack(spacing: 6) {
                    Text(profile.name)
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                    Image(systemName: "sparkles")
                        .font(.system(size: 18))
                        .foregroundStyle(KelinColor.accent)
                }
                Text(profile.subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(KelinColor.textSecondary)
            }

            HStack(spacing: 6) {
                Circle()
                    .fill(KelinColor.accent)
                    .frame(width: 6, height: 6)
                Text(String(localized: "帮过 \(profile.helpCount) 次"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textPrimary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(KelinColor.surfaceSecondary)
            .clipShape(Capsule())
            .padding(.top, 14)
        }
    }

    private var spiritSeedVisual: some View {
        ZStack {
            orbitRing(
                diameter: 104,
                color: KelinColor.accent,
                dash: [4, 8],
                opacity: 0.16,
                lineWidth: 1.5,
                period: 18
            )
            orbitRing(
                diameter: 88,
                color: KelinColor.primaryTint,
                dash: [2, 6],
                opacity: 0.1,
                lineWidth: 1,
                period: -24
            )

            ZStack {
                if let avatarImage {
                    Image(uiImage: avatarImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 80, height: 80)
                        .clipShape(Circle())
                } else {
                    Circle()
                        .fill(KelinColor.surfaceSecondary)
                        .frame(width: 80, height: 80)
                        .shadow(color: .black.opacity(0.6), radius: 16, y: 12)
                    LinearGradient(
                        colors: [
                            KelinColor.accentSurface.opacity(0.4),
                            KelinColor.surfacePrimary,
                            KelinColor.backgroundEdge,
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(width: 80, height: 80)
                    .clipShape(Circle())

                    ZStack {
                        Circle()
                            .fill(KelinColor.accent.opacity(0.25))
                            .frame(width: 40, height: 40)
                            .blur(radius: 4)
                        Capsule()
                            .fill(KelinColor.primaryTint)
                            .frame(width: 16, height: 20)
                            .shadow(color: KelinColor.accent, radius: 8)
                            .opacity(reduceMotion || !corePulse ? 1 : 0.45)
                    }

                    Circle()
                        .fill(KelinColor.textPrimary.opacity(0.7))
                        .frame(width: 6, height: 6)
                        .blur(radius: 0.5)
                        .offset(x: 18, y: -14)
                }
            }
        }
        .frame(width: 112, height: 112)
        .task(id: profile.avatarURL) {
            avatarImage = nil
            guard let urlString = profile.avatarURL, let url = URL(string: urlString) else { return }
            guard let (data, response) = try? await URLSession.shared.data(from: url),
                  let http = response as? HTTPURLResponse,
                  http.statusCode == 200,
                  let image = UIImage(data: data)
            else {
                return
            }
            avatarImage = image
        }
    }

    private func orbitRing(
        diameter: CGFloat,
        color: Color,
        dash: [CGFloat],
        opacity: Double,
        lineWidth: CGFloat,
        period: Double
    ) -> some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 360 : 1 / 30)) { timeline in
            let angle = reduceMotion
                ? 0.0
                : timeline.date.timeIntervalSinceReferenceDate / abs(period) * 360 * (period < 0 ? -1 : 1)
            Circle()
                .stroke(
                    color.opacity(opacity),
                    style: StrokeStyle(lineWidth: lineWidth, dash: dash)
                )
                .frame(width: diameter, height: diameter)
                .rotationEffect(.degrees(angle))
        }
    }

    private var skillsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(KelinColor.accent)
                        .frame(width: 4, height: 14)
                    Text(String(localized: "公开技能"))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                }
                Spacer(minLength: 8)
                Text(String(localized: "\(profile.publicSkills.count) 项已就绪"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
            }
            .padding(.horizontal, 4)

            VStack(spacing: 12) {
                if profile.publicSkills.isEmpty {
                    Text(String(localized: "还没有对外的本事"))
                        .font(.system(size: 15))
                        .foregroundStyle(KelinColor.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(KelinSpacing.standard)
                        .background(KelinColor.surfacePrimary)
                        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
                } else {
                    ForEach(profile.publicSkills) { skill in
                        skillCard(skill)
                    }
                }
            }

            if showsChatButton {
                Button(action: onChat) {
                    HStack(spacing: KelinSpacing.small) {
                        Image(systemName: "bubble.left.fill")
                            .font(.system(size: 16))
                        Text(String(localized: "对话"))
                    }
                }
                .buttonStyle(.kelinPrimary)
                .padding(.top, KelinSpacing.largeSection)
            }
        }
        .padding(.top, 16)
    }

    private func skillCard(_ skill: AskSpiritPublicSkill) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(KelinColor.accentSurface)
                        .frame(width: 32, height: 32)
                        .overlay {
                            Image(systemName: skill.symbol)
                                .font(.system(size: 18))
                                .foregroundStyle(skillIconColor(skill.rankTint))
                        }
                    Text(skill.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if !skill.rankTitle.isEmpty, skill.rankTitle != "—" {
                    Text(skill.rankTitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(rankColor(skill.rankTint))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(KelinColor.accentSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                        .fixedSize()
                }
            }
            if !skill.summary.isEmpty {
                Text(skill.summary)
                    .font(.system(size: 15))
                    .foregroundStyle(KelinColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 40)
            }
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 4, y: 1)
    }

    private func skillIconColor(_ tint: AskSpiritSkillRankTint) -> Color {
        switch tint {
        case .cold:
            KelinColor.accentCold
        case .warm:
            KelinColor.accentWarm
        case .accent:
            KelinColor.accent
        }
    }

    private func rankColor(_ tint: AskSpiritSkillRankTint) -> Color {
        skillIconColor(tint)
    }
}

#Preview("精灵详情") {
    AskSpiritDetailView(profile: .forName("雾生")!, showsChatButton: true, onBack: {})
}
