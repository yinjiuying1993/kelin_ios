import SwiftUI

struct CraftView: View {
    let board: CraftBoard
    var isLoading: Bool = false
    var loadError: AppError? = nil
    var isEmpty: Bool = false
    var hasMore: Bool = false
    var spiritStageImageName: String = "whelp_image"
    let onRoom: () -> Void
    let onAsk: () -> Void
    var onMessages: () -> Void = {}
    let onRedeem: () -> Void
    let onTeach: () -> Void
    let onSkill: (CraftSkill) -> Void
    var onRetry: (() -> Void)? = nil
    var onLoadMore: (() -> Void)? = nil

    var body: some View {
        ZStack {
            KelinColor.backgroundBase
                .ignoresSafeArea()

            VStack(spacing: 0) {
                title
                if let loadError {
                    errorBanner(loadError)
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        treasuryCard
                        if isEmpty {
                            emptySkillsHeader
                            CraftEmptyTeachSection(
                                spiritStageImageName: spiritStageImageName,
                                onTeach: onTeach
                            )
                        } else {
                            listHeader
                            VStack(spacing: 12) {
                                ForEach(board.skills) { skill in
                                    skillCard(skill)
                                        .onAppear {
                                            guard hasMore, skill.id == board.skills.last?.id else { return }
                                            onLoadMore?()
                                        }
                                }
                            }
                            footer
                        }
                    }
                    .padding(.horizontal, KelinSpacing.pageHorizontal)
                    .padding(.top, 8)
                    .padding(.bottom, isEmpty ? KelinSpacing.section : 12)
                }
                .scrollIndicators(.hidden)
                .scrollContentBackground(.hidden)
                .overlay {
                    if isLoading && board.skills.isEmpty {
                        ProgressView()
                    }
                }
                bottomBar
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private var title: some View {
        Text(String(localized: "传艺"))
            .font(.system(size: 23, weight: .semibold))
            .foregroundStyle(KelinColor.textPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .accessibilityAddTraits(.isHeader)
    }

    private var treasuryCard: some View {
        Button(action: onRedeem) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(KelinColor.accent)
                        Text(String(localized: "传艺总蕴"))
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(KelinColor.textSecondary)
                    }
                    Spacer(minLength: 8)
                    HStack(spacing: 2) {
                        Text(String(localized: "积分与兑换"))
                            .font(.system(size: 14))
                            .foregroundStyle(KelinColor.textSecondary)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(KelinColor.textSecondary)
                    }
                }
                .padding(.bottom, 10)

                HStack(alignment: .firstTextBaseline) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(board.treasury.points)")
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(KelinColor.textPrimary)
                        Text(String(localized: "分"))
                            .font(.system(size: 15))
                            .foregroundStyle(KelinColor.textSecondary)
                    }
                    Spacer(minLength: 8)
                    Text(String(localized: "距玩偶兑换还差 \(board.treasury.redeemGap) 分"))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(KelinColor.accentCold)
                        .multilineTextAlignment(.trailing)
                }
                .padding(.bottom, 12)

                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(KelinColor.surfaceSecondary)
                        Capsule()
                            .fill(KelinColor.accent)
                            .frame(width: geometry.size.width * board.treasury.progress)
                    }
                }
                .frame(height: 6)
            }
            .padding(KelinSpacing.standard)
            .background {
                RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous)
                    .fill(KelinColor.surfacePrimary)
                    .overlay(alignment: .topTrailing) {
                        Circle()
                            .fill(KelinColor.accent.opacity(0.10))
                            .frame(width: 128, height: 128)
                            .blur(radius: 24)
                            .offset(x: 32, y: -32)
                    }
            }
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous)
                    .stroke(KelinColor.borderSubtle, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "传艺总蕴 \(board.treasury.points) 分，距玩偶兑换还差 \(board.treasury.redeemGap) 分"))
        .accessibilityHint(String(localized: "积分与兑换"))
    }

    private var emptySkillsHeader: some View {
        HStack {
            HStack(spacing: 8) {
                Text(String(localized: "已授本事"))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
                Text(String(localized: "\(board.skills.count)项"))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(KelinColor.surfaceSecondary)
                    .clipShape(Capsule())
            }
            Spacer(minLength: 8)
            Text(String(localized: "未受艺"))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.85))
                .tracking(1)
        }
        .padding(.top, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "已授本事 \(board.skills.count) 项，未受艺"))
    }

    private func errorBanner(_ error: AppError) -> some View {
        let copy = ErrorCopy.app(error)
        return HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text(copy.title)
                    .font(.system(size: 13, weight: .semibold))
                Text(copy.message)
                    .font(.system(size: 12))
            }
            .foregroundStyle(KelinColor.textPrimary)
            Spacer(minLength: 8)
            if onRetry != nil {
                Button(String(localized: "重试")) { onRetry?() }
                    .font(.system(size: 12, weight: .semibold))
            }
        }
        .padding(KelinSpacing.compact)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .padding(.bottom, 4)
    }

    private var listHeader: some View {
        HStack {
            HStack(spacing: 8) {
                Text(String(localized: "已授本事"))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
                Text(String(localized: "\(board.skills.count)项"))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(KelinColor.surfaceSecondary)
                    .clipShape(Capsule())
            }
            Spacer(minLength: 8)
            Text(String(localized: "按最近传艺从新到旧"))
                .font(.system(size: 12))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.8))
        }
        .padding(.top, 6)
        .accessibilityElement(children: .combine)
    }

    private func skillCard(_ skill: CraftSkill) -> some View {
        Button {
            onSkill(skill)
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            Text(skill.title)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(KelinColor.textPrimary)
                                .lineLimit(1)
                            visibilityChip(isPublic: skill.isPublic)
                        }
                        HStack(spacing: 8) {
                            Text(skill.rankTitle)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(skill.isPublic ? KelinColor.accentWarm : KelinColor.textSecondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    skill.isPublic
                                        ? KelinColor.accentWarm.opacity(0.15)
                                        : KelinColor.surfaceSecondary
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                            Text("•")
                                .font(.system(size: 11))
                                .foregroundStyle(KelinColor.textSecondary.opacity(0.55))
                            Text(String(localized: "\(skill.points) 分"))
                                .font(.system(size: 13))
                                .foregroundStyle(KelinColor.textSecondary)
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.6))
                        .padding(.top, 2)
                        .accessibilityHidden(true)
                }

                Rectangle()
                    .fill(Color.white.opacity(0.05))
                    .frame(height: 1)

                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "clock")
                            .font(.system(size: 12))
                            .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                        Text(String(localized: "最近传授 \(skill.lastTaught)"))
                            .font(.system(size: 12))
                            .foregroundStyle(KelinColor.textSecondary)
                    }
                    Spacer(minLength: 8)
                    Text(String(localized: "距下一级还差 \(skill.pointsToNextRank) 分"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.accentCold)
                }
            }
            .padding(KelinSpacing.standard)
            .background(KelinColor.surfacePrimary)
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous)
                    .stroke(KelinColor.borderSubtle, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(skillAccessibility(skill))
    }

    private func visibilityChip(isPublic: Bool) -> some View {
        Text(isPublic ? String(localized: "已公开") : String(localized: "未公开"))
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(isPublic ? KelinColor.accent : KelinColor.textSecondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(isPublic ? KelinColor.accentSurface : KelinColor.surfaceSecondary)
            .clipShape(Capsule())
            .fixedSize()
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Image(systemName: "pencil.line")
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.accent.opacity(0.6))
            Text(String(localized: "心有所得，皆可交付与它相记。"))
                .font(.system(size: 12))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    private var bottomBar: some View {
        VStack(spacing: 10) {
            if !isEmpty {
                CraftTeachPrimaryButton(action: onTeach)
                    .padding(.horizontal, KelinSpacing.pageHorizontal)
            }

            RoomDockView(
                primaryAction: .chat,
                selection: .craft,
                chrome: .tabBar,
                onPrimary: onRoom,
                onCraft: {},
                onAsk: onAsk,
                onMessages: onMessages
            )
            .padding(.horizontal, KelinSpacing.pageHorizontal)
        }
        .padding(.top, 8)
        .padding(.bottom, KelinSpacing.standard)
    }

    private func skillAccessibility(_ skill: CraftSkill) -> String {
        let visibility = skill.isPublic ? String(localized: "已公开") : String(localized: "未公开")
        return String(
            localized: "\(skill.title)，\(visibility)，\(skill.rankTitle)，\(skill.points) 分，最近传授 \(skill.lastTaught)，距下一级还差 \(skill.pointsToNextRank) 分"
        )
    }
}

#Preview("传艺") {
    NavigationStack {
        CraftView(
            board: .sample,
            onRoom: {},
            onAsk: {},
            onRedeem: {},
            onTeach: {},
            onSkill: { _ in }
        )
    }
}

#Preview("传艺 · 未受艺") {
    NavigationStack {
        CraftView(
            board: CraftBoard(
                treasury: CraftTreasury(points: 0, redeemThreshold: 1000, redeemGap: 1000),
                skills: []
            ),
            isEmpty: true,
            spiritStageImageName: "whelp_image",
            onRoom: {},
            onAsk: {},
            onRedeem: {},
            onTeach: {},
            onSkill: { _ in }
        )
    }
}
