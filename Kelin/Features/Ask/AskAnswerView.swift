import SwiftUI

struct AskAnswerView: View {
    @Bindable var viewModel: AskAnswerViewModel
    let onBack: () -> Void
    let onReview: () -> Void

    @State private var followUpText = ""
    @FocusState private var isInputFocused: Bool

    private var presentation: AskAnswerContent { viewModel.header }

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [
                    KelinColor.accent.opacity(0.08),
                    KelinColor.surfacePrimary.opacity(0.4),
                    Color.clear,
                ],
                center: UnitPoint(x: 0.5, y: 0.18),
                startRadius: 0,
                endRadius: 420
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                navigationHeader
                ScrollView {
                    VStack(spacing: 16) {
                        sceneBadge
                        if let message = viewModel.followUpErrorMessage {
                            followUpErrorBanner(message)
                        }
                        ForEach(Array(viewModel.turns.enumerated()), id: \.offset) { index, turn in
                            if turn.role == "user" {
                                userBubble(turn.text, isFirst: index == 0)
                            } else {
                                spiritBubble(turn.text, isFirstSpirit: isFirstSpiritTurn(at: index))
                            }
                        }
                        if viewModel.isReviewPending {
                            reviewCard
                        }
                    }
                    .padding(.horizontal, KelinSpacing.pageHorizontal)
                    .padding(.top, 16)
                    .padding(.bottom, 100)
                    .frame(maxWidth: .infinity)
                    .background {
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture { isInputFocused = false }
                    }
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)

                composerBar
            }
        }
        .background(KelinColor.backgroundBase)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private var navigationHeader: some View {
        ZStack {
            VStack(spacing: 2) {
                HStack(spacing: 4) {
                    Text(presentation.answererName)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(KelinColor.textPrimary)
                    Text(String(localized: "为你解答"))
                        .font(.system(size: 13))
                        .foregroundStyle(KelinColor.textSecondary)
                }
                Group {
                    if presentation.skillTitle.isEmpty {
                        Text(presentation.rankTitle)
                    } else {
                        Text("《\(presentation.skillTitle)》· \(presentation.rankTitle)")
                    }
                }
                .font(.system(size: 11))
                .foregroundStyle(KelinColor.accentWarm.opacity(0.9))
                .lineLimit(1)
            }
            .frame(maxWidth: 220)
            .accessibilityElement(children: .combine)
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

                Spacer(minLength: 0)

                Button {} label: {
                    Image(systemName: "bookmark")
                        .font(.system(size: 16))
                        .foregroundStyle(KelinColor.textSecondary)
                        .frame(width: 32, height: 32)
                        .background(KelinColor.surfaceSecondary)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "书签记录"))
            }
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: 56)
        .background(KelinColor.backgroundBase.opacity(0.92))
    }

    private var sceneBadge: some View {
        Text(presentation.sceneBadge)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(KelinColor.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(KelinColor.surfaceSecondary.opacity(0.6))
            .clipShape(Capsule())
            .frame(maxWidth: .infinity)
    }

    private func isFirstSpiritTurn(at index: Int) -> Bool {
        !viewModel.turns.prefix(index).contains { $0.role == "spirit" }
    }

    private func followUpErrorBanner(_ message: String) -> some View {
        Text(message)
            .font(.system(size: 13))
            .foregroundStyle(KelinColor.accentWarm)
            .padding(KelinSpacing.standard)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KelinColor.surfaceSecondary.opacity(0.9))
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
    }

    private func userBubble(_ text: String, isFirst: Bool) -> some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text(text)
                .font(.system(size: 15))
                .foregroundStyle(KelinColor.textPrimary)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(KelinColor.accentSurface)
                .clipShape(
                    UnevenRoundedRectangle(
                        topLeadingRadius: 16,
                        bottomLeadingRadius: 16,
                        bottomTrailingRadius: 4,
                        topTrailingRadius: 16
                    )
                )
                .overlay {
                    UnevenRoundedRectangle(
                        topLeadingRadius: 16,
                        bottomLeadingRadius: 16,
                        bottomTrailingRadius: 4,
                        topTrailingRadius: 16
                    )
                    .stroke(KelinColor.accent.opacity(0.2), lineWidth: 1)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.leading, 40)

            if isFirst {
                Text(String(localized: "已送达"))
                    .font(.system(size: 11))
                    .foregroundStyle(KelinColor.textSecondary.opacity(0.6))
                    .padding(.trailing, 4)
            }
        }
    }

    private func spiritBubble(_ text: String, isFirstSpirit: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                Circle()
                    .fill(KelinColor.accent.opacity(0.2))
                    .frame(width: 36, height: 36)
                    .blur(radius: 4)
                Circle()
                    .fill(KelinColor.surfaceSecondary)
                    .frame(width: 36, height: 36)
                    .overlay {
                        Image(systemName: "sparkles")
                            .font(.system(size: 18))
                            .foregroundStyle(KelinColor.primaryTint.opacity(0.9))
                    }
                    .overlay {
                        Circle()
                            .stroke(KelinColor.accent.opacity(0.3), lineWidth: 1)
                    }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(presentation.answererName)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(KelinColor.textPrimary)
                    HStack(spacing: 2) {
                        Image(systemName: "medal.fill")
                            .font(.system(size: 9))
                        Text(presentation.rankTitle)
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundStyle(KelinColor.accentWarm)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(KelinColor.accentSurface)
                    .overlay {
                        Capsule()
                            .stroke(KelinColor.accentWarm.opacity(0.2), lineWidth: 1)
                    }
                    .clipShape(Capsule())
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text(text)
                        .font(.system(size: 15))
                        .foregroundStyle(KelinColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(KelinColor.surfacePrimary)
                .clipShape(
                    UnevenRoundedRectangle(
                        topLeadingRadius: 4,
                        bottomLeadingRadius: 16,
                        bottomTrailingRadius: 16,
                        topTrailingRadius: 16
                    )
                )
                .overlay {
                    UnevenRoundedRectangle(
                        topLeadingRadius: 4,
                        bottomLeadingRadius: 16,
                        bottomTrailingRadius: 16,
                        topTrailingRadius: 16
                    )
                    .stroke(KelinColor.surfaceSecondary.opacity(0.4), lineWidth: 1)
                }

                if isFirstSpirit {
                    HStack {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(KelinColor.accentWarm)
                                .frame(width: 6, height: 6)
                            Text(presentation.skillFooter)
                                .font(.system(size: 11))
                                .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                        }
                        Spacer(minLength: 8)
                        Text(presentation.timeFooter)
                            .font(.system(size: 11))
                            .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                    }
                    .padding(.horizontal, 4)
                }
            }
        }
    }

    private var reviewCard: some View {
        Button(action: onReview) {
            HStack(spacing: 12) {
                Circle()
                    .fill(KelinColor.accentSurface)
                    .frame(width: 32, height: 32)
                    .overlay {
                        Image(systemName: "text.bubble")
                            .font(.system(size: 16))
                            .foregroundStyle(KelinColor.accent)
                    }
                    .overlay {
                        Circle()
                            .stroke(KelinColor.accent.opacity(0.2), lineWidth: 1)
                    }

                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "结束本次解答并评价"))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(KelinColor.textPrimary)
                    Text(String(localized: "去评定本次心境得分，提交后本次提问即收存归档"))
                        .font(.system(size: 11))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 16))
                    .foregroundStyle(KelinColor.textSecondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KelinColor.surfacePrimary.opacity(0.8))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(KelinColor.accent.opacity(0.3), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .padding(.leading, 46)
    }

    @ViewBuilder
    private var composerBar: some View {
        if viewModel.isReviewPending {
            composerContent
        }
    }

    private var composerContent: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(KelinColor.surfaceSecondary.opacity(0.4))
                .frame(height: 1)
            HStack(alignment: .bottom, spacing: 8) {
                TextField(
                    String(localized: "继续向\(presentation.answererName)追问..."),
                    text: $followUpText,
                    axis: .vertical
                )
                .font(.system(size: 15))
                .foregroundStyle(KelinColor.textPrimary)
                .lineLimit(1...4)
                .focused($isInputFocused)
                .disabled(!viewModel.canSendFollowUp)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(KelinColor.surfaceSecondary)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(
                            isInputFocused
                                ? KelinColor.accent.opacity(0.6)
                                : KelinColor.surfaceSecondary.opacity(0.3),
                            lineWidth: 1
                        )
                }

                Button(action: sendFollowUp) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                        .frame(width: 40, height: 40)
                        .background(KelinColor.accent)
                        .clipShape(Circle())
                        .shadow(color: KelinColor.accent.opacity(0.25), radius: 6, y: 2)
                }
                .buttonStyle(.plain)
                .disabled(
                    followUpText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        || !viewModel.canSendFollowUp
                        || viewModel.isSending
                )
            }
            .padding(.horizontal, KelinSpacing.pageHorizontal)
            .padding(.vertical, 10)
            .background(KelinColor.backgroundBase.opacity(0.92))
        }
    }

    private func sendFollowUp() {
        let trimmed = followUpText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, viewModel.canSendFollowUp else { return }
        followUpText = ""
        isInputFocused = false
        Task {
            await viewModel.sendFollowUp(trimmed)
        }
    }
}

#Preview("解答") {
    AskAnswerPreviewContainer()
}

@MainActor
private struct AskAnswerPreviewContainer: View {
    private let viewModel: AskAnswerViewModel

    init() {
        let content = AskAnswerContent.sample(question: "今天下暴雨，路灯的光晕在积水里全散开了…")
        viewModel = AskAnswerViewModel(
            initialContent: content,
            askService: MockAskService(),
            clientIDs: V3ClientIDStore(localStore: LocalStore(modelContainer: try! KelinModelContainerFactory.makeInMemoryContainer())),
            accountUserID: { UUID() },
            usesRemoteAPI: false,
            isOffline: false
        )
    }

    var body: some View {
        AskAnswerView(viewModel: viewModel, onBack: {}, onReview: {})
    }
}
