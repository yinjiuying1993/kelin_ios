import SwiftUI

struct AskAllQuestionsView: View {
    @Bindable var viewModel: AskAllQuestionsViewModel
    let onBack: () -> Void
    let onReview: (String) -> Void
    let onOpenDetail: (String) -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    listHeader
                    if let message = viewModel.loadErrorMessage {
                        loadErrorBanner(message)
                    }
                    filterBar
                    VStack(spacing: 12) {
                        ForEach(viewModel.items) { item in
                            historyCard(item)
                        }
                    }
                    if viewModel.hasMore {
                        Button {
                            Task { await viewModel.loadMore() }
                        } label: {
                            Text(viewModel.isLoading ? String(localized: "加载中…") : String(localized: "加载更多"))
                                .kelinFont(KelinTypography.secondary)
                                .foregroundStyle(KelinColor.accent)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.plain)
                        .disabled(viewModel.isLoading)
                    }
                    footerNote
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.bottom, KelinSpacing.section)
            }
            .scrollIndicators(.hidden)
        }
        .background(KelinColor.backgroundBase)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private var header: some View {
        KelinPageHeader(
            title: String(localized: "全部问答"),
            onBack: onBack
        )
        .background(KelinColor.backgroundBase.opacity(0.92))
    }

    private var listHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(String(localized: "全部问答"))
                    .kelinFont(KelinTypography.pageTitle)
                    .foregroundStyle(KelinColor.textPrimary)
                Text(String(localized: "已加载 \(viewModel.loadedCount) 条求教沉思"))
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(KelinColor.textSecondary)
            }
            Spacer(minLength: 8)
            Button {} label: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 18))
                    .foregroundStyle(KelinColor.textSecondary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "搜索问答"))
        }
        .padding(.vertical, 12)
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(
                    title: String(localized: "全部"),
                    isSelected: viewModel.filter == .all,
                    showsPulse: viewModel.filter == .all
                ) {
                    Task { await viewModel.setFilter(.all) }
                }
                filterChip(
                    title: String(localized: "已评价"),
                    isSelected: viewModel.filter == .reviewed,
                    showsPulse: false
                ) {
                    Task { await viewModel.setFilter(.reviewed) }
                }
                filterChip(
                    title: String(localized: "未评价"),
                    isSelected: viewModel.filter == .pending,
                    showsPulse: false
                ) {
                    Task { await viewModel.setFilter(.pending) }
                }
            }
            .padding(.vertical, 2)
        }
        .padding(.bottom, 16)
    }

    private func filterChip(
        title: String,
        isSelected: Bool,
        showsPulse: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if showsPulse {
                    Circle()
                        .fill(KelinColor.accent)
                        .frame(width: 6, height: 6)
                }
                Text(title)
                    .kelinFont(KelinTypography.label)
            }
            .foregroundStyle(isSelected ? KelinColor.accent : KelinColor.textSecondary)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(isSelected ? KelinColor.accentSurface : KelinColor.surfacePrimary)
            .clipShape(Capsule())
            .shadow(color: isSelected ? KelinColor.accent.opacity(0.12) : .clear, radius: 4, y: 1)
        }
        .buttonStyle(.plain)
    }

    private func historyCard(_ item: AskHistoryItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Circle()
                        .fill(dotColor(item.dotTone))
                        .frame(width: 8, height: 8)
                        .shadow(color: dotColor(item.dotTone).opacity(0.5), radius: 4)
                    Text(item.answerer)
                        .kelinFont(KelinTypography.label)
                        .foregroundStyle(KelinColor.textPrimary)
                        .lineLimit(1)
                    Text(item.rankTitle)
                        .kelinFont(KelinTypography.label)
                        .foregroundStyle(rankForeground(item))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(rankBackground(item))
                        .clipShape(Capsule())
                        .fixedSize()
                }
                Spacer(minLength: 8)
                HStack(spacing: 2) {
                    if !item.askedAt.isEmpty && item.askedAt != "—" {
                        Text(item.askedAt)
                            .kelinFont(KelinTypography.label)
                            .foregroundStyle(KelinColor.textSecondary)
                    }
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.6))
                }
            }

            Text(item.question)
                .kelinFont(KelinTypography.body)
                .foregroundStyle(KelinColor.textPrimary)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack {
                if !item.skillTitle.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: item.skillSymbol)
                            .font(.system(size: 14))
                            .foregroundStyle(skillTintColor(item.skillTint))
                        Text(item.skillTitle)
                            .kelinFont(KelinTypography.secondary)
                            .foregroundStyle(KelinColor.textSecondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                reviewTrailing(item)
            }
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 8, y: 2)
        .contentShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .onTapGesture { onOpenDetail(item.id) }
    }

    @ViewBuilder
    private func reviewTrailing(_ item: AskHistoryItem) -> some View {
        switch item.review {
        case .pending:
            HStack(spacing: 8) {
                Text(String(localized: "待评价"))
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(KelinColor.accentWarm)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(KelinColor.accentWarm.opacity(0.1))
                    .overlay {
                        Capsule()
                            .stroke(KelinColor.accentWarm.opacity(0.2), lineWidth: 1)
                    }
                    .clipShape(Capsule())
                Button {
                    onReview(item.id)
                } label: {
                    HStack(spacing: 2) {
                        Text(String(localized: "去评价"))
                            .kelinFont(KelinTypography.label)
                        Image(systemName: "arrow.forward")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(KelinColor.textPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(KelinColor.accent)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        case .verySatisfied:
            reviewBadge(String(localized: "非常满意"), symbol: "face.smiling", color: KelinColor.accentWarm)
        case .satisfied:
            reviewBadge(String(localized: "满意"), symbol: "face.smiling", color: KelinColor.success)
        case .slightlyLacking:
            reviewBadge(String(localized: "略有欠缺"), symbol: "face.smiling", color: KelinColor.textSecondary)
        }
    }

    private func reviewBadge(_ title: String, symbol: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: 12))
            Text(title)
                .kelinFont(KelinTypography.label)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(color.opacity(0.15))
        .overlay {
            Capsule()
                .stroke(color.opacity(0.3), lineWidth: 1)
        }
        .clipShape(Capsule())
    }

    private var footerNote: some View {
        VStack(spacing: 12) {
            Capsule()
                .fill(KelinColor.surfaceSecondary)
                .frame(width: 32, height: 4)
            Text(String(localized: "点击任意记录进入提问详情 · 仅展示由通晓本事的精灵接纳解答的往期记录"))
                .kelinFont(KelinTypography.label)
                .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 280)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 32)
    }

    private func dotColor(_ tone: AskHistoryAnswererTone) -> Color {
        switch tone {
        case .accent:
            KelinColor.accent
        case .warm:
            KelinColor.accentWarm
        case .cold:
            KelinColor.accentCold
        case .secondary:
            KelinColor.textSecondary
        case .pressed:
            Color(red: 116 / 255, green: 101 / 255, blue: 232 / 255)
        }
    }

    private func skillTintColor(_ tone: AskHistoryAnswererTone) -> Color {
        dotColor(tone)
    }

    private func rankForeground(_ item: AskHistoryItem) -> Color {
        item.dotTone == .accent || item.dotTone == .pressed ? KelinColor.accent : KelinColor.textSecondary
    }

    private func rankBackground(_ item: AskHistoryItem) -> Color {
        item.dotTone == .accent || item.dotTone == .pressed ? KelinColor.accentSurface : KelinColor.surfaceSecondary
    }

    private func loadErrorBanner(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(message)
                .kelinFont(KelinTypography.secondary)
                .foregroundStyle(KelinColor.accentWarm)
            Button(String(localized: "重试")) {
                Task { await viewModel.loadInitial() }
            }
            .kelinFont(KelinTypography.secondary)
            .foregroundStyle(KelinColor.accent)
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfaceSecondary.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
        .padding(.bottom, 12)
    }
}

#Preview("全部问答") {
    AskAllQuestionsView(
        viewModel: AskAllQuestionsViewModel(
            askService: MockAskService(),
            isOffline: false,
            usesRemoteAPI: false
        ),
        onBack: {},
        onReview: { _ in },
        onOpenDetail: { _ in }
    )
}
