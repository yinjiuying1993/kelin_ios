import SwiftUI

struct AskReviewView: View {
    @Bindable var viewModel: AskReviewViewModel
    let snapshot: AskReviewSnapshot
    let onBack: () -> Void
    let onSubmitSuccess: () -> Void

    private var answererName: String {
        AskBoard.answererName(from: snapshot.answerer)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: KelinSpacing.section) {
                    snapshotCard
                    if let message = viewModel.submitErrorMessage {
                        submitErrorBanner(message)
                    }
                    if viewModel.isRatingLocked, let locked = viewModel.lockedRating {
                        lockedRatingBanner(locked)
                    }
                    ratingSection
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, KelinSpacing.section)
                .padding(.bottom, KelinSpacing.standard)
            }
            .scrollIndicators(.hidden)

            submitBlock
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, 8)
                .padding(.bottom, KelinSpacing.standard)
                .background(KelinColor.backgroundBase)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(Color.white.opacity(0.06))
                        .frame(height: 1)
                }
        }
        .background(KelinColor.backgroundBase)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private var header: some View {
        ZStack {
            Text(String(localized: "评价"))
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
                .accessibilityAddTraits(.isHeader)

            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(KelinColor.textSecondary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "返回"))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: 56)
        .background(KelinColor.backgroundBase.opacity(0.92))
    }

    private var snapshotCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "books.vertical")
                        .font(.system(size: 14))
                    Text(String(localized: "提问摘要"))
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(KelinColor.accentWarm)

                Spacer(minLength: 8)

                Text(
                    viewModel.isRatingLocked
                        ? String(localized: "已归档")
                        : String(localized: "解答完毕 · 待心契归档")
                )
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(KelinColor.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(KelinColor.surfaceSecondary)
                .clipShape(Capsule())
            }

            Text("「\(snapshot.question)」")
                .font(.system(size: 15))
                .foregroundStyle(KelinColor.textPrimary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Circle()
                    .fill(KelinColor.accentSurface)
                    .frame(width: 20, height: 20)
                    .overlay {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(KelinColor.accent)
                    }
                Group {
                    if snapshot.skillTitle.isEmpty {
                        Text("\(snapshot.answerer) · \(snapshot.rankTitle)")
                    } else {
                        Text("\(snapshot.answerer) · 《\(snapshot.skillTitle)》· \(snapshot.rankTitle)")
                    }
                }
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.textSecondary)
                .lineLimit(1)
            }
            .padding(.top, 4)
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .overlay(alignment: .bottomTrailing) {
            Circle()
                .fill(KelinColor.accent.opacity(0.1))
                .frame(width: 96, height: 96)
                .blur(radius: 20)
                .offset(x: 24, y: 24)
                .allowsHitTesting(false)
        }
    }

    private func submitErrorBanner(_ message: String) -> some View {
        Text(message)
            .font(.system(size: 13))
            .foregroundStyle(KelinColor.accentWarm)
            .padding(KelinSpacing.standard)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KelinColor.surfaceSecondary.opacity(0.9))
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
    }

    private func lockedRatingBanner(_ rating: String) -> some View {
        Text(String(localized: "本次评价已归档为「\(rating)」"))
            .font(.system(size: 13))
            .foregroundStyle(KelinColor.textSecondary)
            .padding(KelinSpacing.standard)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KelinColor.surfaceSecondary.opacity(0.6))
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
    }

    private var ratingSection: some View {
        VStack(alignment: .leading, spacing: KelinSpacing.standard) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text(String(localized: "对\(answererName)的解答满意吗？"))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                    if !viewModel.isRatingLocked {
                        Text("*")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(KelinColor.danger)
                    }
                }
                Text(String(localized: "评价将记入精灵历练，一次提问仅可评价一次"))
                    .font(.system(size: 13))
                    .foregroundStyle(KelinColor.textSecondary)
            }

            HStack(spacing: 8) {
                ForEach(AskRatingChoice.allCases, id: \.self) { choice in
                    ratingButton(choice)
                }
            }
            .disabled(viewModel.isRatingLocked)

            if !viewModel.isRatingLocked {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.seal")
                        .font(.system(size: 14))
                        .foregroundStyle(KelinColor.accent)
                    Text(viewModel.selection.hint(for: answererName))
                        .font(.system(size: 13))
                        .foregroundStyle(KelinColor.accent)
                }
                .padding(.horizontal, 4)
            }
        }
    }

    private func ratingButton(_ choice: AskRatingChoice) -> some View {
        let isSelected = viewModel.selection == choice
        return Button {
            viewModel.selection = choice
        } label: {
            VStack(spacing: 6) {
                ratingIcon(choice, selected: isSelected)
                    .font(.system(size: 24))
                Text(choice.title)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
            }
            .foregroundStyle(isSelected ? KelinColor.textPrimary : KelinColor.textSecondary)
            .frame(maxWidth: .infinity)
            .frame(height: 80)
            .background(isSelected ? KelinColor.accentSurface : KelinColor.surfaceSecondary)
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            .shadow(color: isSelected ? KelinColor.accent.opacity(0.12) : .clear, radius: 8, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private func ratingIcon(_ choice: AskRatingChoice, selected: Bool) -> some View {
        switch choice {
        case .unsatisfied:
            Image(systemName: "face.smiling")
                .foregroundStyle(KelinColor.textSecondary)
                .opacity(selected ? 1 : 0.7)
        case .satisfied:
            Image(systemName: "face.smiling")
                .symbolVariant(selected ? .fill : .none)
                .foregroundStyle(selected ? KelinColor.accent : KelinColor.textSecondary)
        case .verySatisfied:
            Image(systemName: "star.fill")
                .foregroundStyle(selected ? KelinColor.accentWarm : KelinColor.textSecondary)
        }
    }

    private var submitBlock: some View {
        VStack(spacing: 8) {
            if viewModel.isRatingLocked {
                Button(action: onSubmitSuccess) {
                    Text(String(localized: "返回问艺"))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: KelinSize.primaryButtonHeight)
                        .background(KelinColor.surfaceSecondary)
                        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
                }
                .buttonStyle(.plain)
            } else {
                Button(action: submitReview) {
                    HStack(spacing: 8) {
                        if viewModel.isSubmitting {
                            ProgressView()
                                .tint(KelinColor.textPrimary)
                        } else {
                            Image(systemName: "checkmark.circle")
                                .font(.system(size: 18, weight: .medium))
                        }
                        Text(
                            viewModel.isSubmitting
                                ? String(localized: "正在归档契约…")
                                : String(localized: "提交并结束本次答疑")
                        )
                        .font(.system(size: 17, weight: .semibold))
                    }
                    .foregroundStyle(KelinColor.textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: KelinSize.primaryButtonHeight)
                    .background(KelinColor.accent)
                    .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
                    .shadow(color: KelinColor.accent.opacity(0.2), radius: 12, y: 4)
                }
                .buttonStyle(.plain)
                .disabled(!viewModel.canSubmit)
            }

            Text(String(localized: "提交后本次对话将收录至全部问答历史，不再支持继续追问"))
                .font(.system(size: 12))
                .foregroundStyle(KelinColor.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }

    private func submitReview() {
        guard viewModel.canSubmit else { return }
        Task {
            if await viewModel.submit() {
                onSubmitSuccess()
            }
        }
    }
}

#Preview("评价") {
    AskReviewPreviewContainer()
}

@MainActor
private struct AskReviewPreviewContainer: View {
    private let viewModel: AskReviewViewModel
    private let snapshot: AskReviewSnapshot

    init() {
        let questionID = "rain"
        viewModel = AskReviewViewModel(
            questionID: questionID,
            askService: MockAskService(),
            clientIDs: V3ClientIDStore(localStore: LocalStore(modelContainer: try! KelinModelContainerFactory.makeInMemoryContainer())),
            accountUserID: { UUID() },
            usesRemoteAPI: false,
            isOffline: false
        )
        snapshot = AskBoard.sample.reviewSnapshot(questionID: questionID)!
    }

    var body: some View {
        AskReviewView(
            viewModel: viewModel,
            snapshot: snapshot,
            onBack: {},
            onSubmitSuccess: {}
        )
        .task {
            await viewModel.load()
        }
    }
}
