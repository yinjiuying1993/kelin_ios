import SwiftUI

struct CraftRedeemView: View {
    @Bindable var viewModel: CraftRedeemViewModel
    let onBack: () -> Void

    private var treasury: CraftTreasury { viewModel.treasury }

    private var progressPercent: Int {
        Int((treasury.progress * 100).rounded())
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: 16) {
                    if viewModel.isLoading, viewModel.status == nil {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                    }
                    if let message = viewModel.loadErrorMessage {
                        loadErrorBanner(message)
                    }
                    pointsHeroCard
                    dollCard
                    redeemChannelCard
                    boundaryNote
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, 8)
                .padding(.bottom, KelinSpacing.section)
            }
            .scrollIndicators(.hidden)
        }
        .background(KelinColor.backgroundBase)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private func loadErrorBanner(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(message)
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.accentWarm)
            Button(String(localized: "重试")) {
                Task { await viewModel.load() }
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(KelinColor.accent)
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfaceSecondary.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
    }

    private var header: some View {
        ZStack {
            Text(String(localized: "积分与兑换"))
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)

            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "返回"))

                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: 56)
        .background(KelinColor.backgroundBase.opacity(0.92))
    }

    private var pointsHeroCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(String(localized: "当前累计总积分"))
                    .font(.system(size: 13))
                    .foregroundStyle(KelinColor.textSecondary)
                Spacer(minLength: 8)
                HStack(spacing: 4) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 12))
                    Text(String(localized: "全技艺沉淀"))
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(KelinColor.accentCold)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(KelinColor.surfaceSecondary)
                .clipShape(Capsule())
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(treasury.points)")
                    .font(.system(size: 42, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
                Text(String(localized: "分"))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(KelinColor.textSecondary)
            }
            .padding(.top, 12)
            .padding(.bottom, 16)

            VStack(spacing: 8) {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(KelinColor.surfaceSecondary)
                        Capsule()
                            .fill(KelinColor.accent)
                            .frame(width: max(4, proxy.size.width * treasury.progress))
                    }
                }
                .frame(height: 8)

                HStack {
                    Text(String(localized: "距 \(treasury.redeemThreshold) 还差 \(treasury.redeemGap) 分"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.accent)
                    Spacer(minLength: 8)
                    Text("\(progressPercent)% / \(treasury.redeemThreshold)")
                        .font(.system(size: 12))
                        .foregroundStyle(KelinColor.textSecondary)
                }
            }

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "checkmark.seal")
                    .font(.system(size: 14))
                    .foregroundStyle(KelinColor.accentWarm)
                    .padding(.top, 2)
                Text(String(localized: "累积满 \(treasury.redeemThreshold) 分后，可获得寄灵玩偶兑付资格。相伴与传艺的每分心意皆在此凝结。"))
                    .font(.system(size: 13))
                    .foregroundStyle(KelinColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 16)
            .padding(.horizontal, -KelinSpacing.standard)
            .padding(.bottom, -KelinSpacing.standard)
            .padding(12)
            .background(KelinColor.surfaceSecondary.opacity(0.4))
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .overlay(alignment: .topTrailing) {
            Circle()
                .fill(KelinColor.accent.opacity(0.1))
                .frame(width: 176, height: 176)
                .blur(radius: 40)
                .offset(x: 40, y: -40)
                .allowsHitTesting(false)
        }
    }

    private var dollCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "gift")
                        .font(.system(size: 18))
                        .foregroundStyle(KelinColor.accent)
                    Text(String(localized: "关于实物玩偶"))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                }
                Spacer(minLength: 8)
                Text(String(localized: "孤本相赠"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(KelinColor.surfaceSecondary)
                    .clipShape(Capsule())
            }

            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                KelinColor.surfaceSecondary,
                                KelinColor.accentSurface.opacity(0.5),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(height: 144)
                    .overlay {
                        Image(systemName: "teddybear.fill")
                            .font(.system(size: 56))
                            .foregroundStyle(KelinColor.primaryTint.opacity(0.35))
                    }

                LinearGradient(
                    colors: [
                        KelinColor.surfacePrimary,
                        KelinColor.surfacePrimary.opacity(0.3),
                        Color.clear,
                    ],
                    startPoint: .bottom,
                    endPoint: .top
                )

                HStack {
                    Text(String(localized: "手作温存 · 灵息具象"))
                        .font(.system(size: 12))
                        .foregroundStyle(KelinColor.textPrimary.opacity(0.9))
                    Spacer(minLength: 8)
                    Text(String(localized: "由手作工坊寄出"))
                        .font(.system(size: 12))
                        .foregroundStyle(KelinColor.accentWarm)
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            bullet(String(localized: "兑付寄赠一只随机形态玩偶，由手作工坊逐一缝缀寄出，不可指定具体款式。"))
            bullet(String(localized: "兑付完成后积分不减少，羁绊记录与数值永久留存。"))
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var redeemChannelCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(String(localized: "兑付资格通道"))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
                Spacer(minLength: 8)
                HStack(spacing: 4) {
                    Image(systemName: channelLockIcon)
                        .font(.system(size: 12))
                    Text(channelStatusLabel)
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(KelinColor.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(KelinColor.surfaceSecondary)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 16))
                        .foregroundStyle(KelinColor.accentWarm)
                    Text(String(localized: "通道指引"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.accentWarm)
                }
                Text(String(localized: "满 \(treasury.redeemThreshold) 分后开启联系客服兑付通道。本界面无商城、无支付、无款式选择，仅作一对一工坊交接。"))
                    .font(.system(size: 13))
                    .foregroundStyle(KelinColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KelinColor.surfaceSecondary.opacity(0.7))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            Button {} label: {
                HStack(spacing: 8) {
                    Image(systemName: "person.crop.circle")
                        .font(.system(size: 18))
                    Text(contactButtonTitle)
                    .font(.system(size: 17, weight: .semibold))
                }
                .foregroundStyle(viewModel.isEligibleForContact ? KelinColor.textPrimary : KelinColor.textSecondary.opacity(0.5))
                .frame(maxWidth: .infinity)
                .frame(height: KelinSize.primaryButtonHeight)
                .background(viewModel.isEligibleForContact ? KelinColor.accent : KelinColor.surfaceSecondary)
                .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(!viewModel.isEligibleForContact)

            HStack(spacing: 6) {
                Image(systemName: "clock")
                    .font(.system(size: 12))
                Text(String(localized: "客服工作时辰：辰时至酉时 (09:00 - 18:00)"))
                    .font(.system(size: 12))
            }
            .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
            .frame(maxWidth: .infinity)
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var boundaryNote: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "leaf")
                .font(.system(size: 14))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.6))
                .padding(.top, 2)
            Text(String(localized: "不提供购买积分、转让积分的入口。相处与传艺获得的认可，不可转赠，仅属于你与寄灵。"))
                .font(.system(size: 12))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.6))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 12)
    }

    private var channelLockIcon: String {
        if viewModel.hasCompletedRedeem {
            return "checkmark.seal.fill"
        }
        return viewModel.isEligibleForContact ? "lock.open" : "lock"
    }

    private var channelStatusLabel: String {
        if viewModel.hasCompletedRedeem {
            return String(localized: "已兑付")
        }
        return viewModel.isEligibleForContact
            ? String(localized: "已解锁")
            : String(localized: "未解锁")
    }

    private var contactButtonTitle: String {
        if viewModel.hasCompletedRedeem {
            return String(localized: "已完成玩偶兑付")
        }
        if viewModel.isEligibleForContact {
            return String(localized: "联系客服兑付")
        }
        return String(localized: "联系客服兑付 (需满 \(treasury.redeemThreshold) 分)")
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(KelinColor.accent)
                .frame(width: 6, height: 6)
                .padding(.top, 6)
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(KelinColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

#Preview("积分与兑换") {
    let treasury = CraftBoard.sample.treasury
    CraftRedeemView(
        viewModel: CraftRedeemViewModel(
            craftService: MockCraftService(),
            usesRemoteAPI: false,
            isOffline: false,
            fallbackTreasury: treasury
        ),
        onBack: {}
    )
}
