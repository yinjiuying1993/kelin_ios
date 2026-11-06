import SwiftUI

struct CraftSelfTestView: View {
    let context: CraftSelfTestContext
    @Bindable var viewModel: CraftSelfTestViewModel
    let onBack: () -> Void
    let onFinish: () -> Void
    let onTuneDescription: () -> Void

    @State private var inputText = ""
    @State private var satisfiedKeys: Set<String> = []
    @FocusState private var isInputFocused: Bool

    var body: some View {
        ZStack(alignment: .bottom) {
            KelinColor.backgroundBase.ignoresSafeArea()

            VStack(spacing: 0) {
                header
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: KelinSpacing.section) {
                            sandboxBanner
                            VStack(spacing: KelinSpacing.section) {
                                if let statusMessage = viewModel.statusMessage {
                                    statusBanner(statusMessage)
                                }
                                ForEach(viewModel.messages) { message in
                                    messageView(message)
                                        .id(message.id)
                                }
                            }
                        }
                        .padding(.horizontal, KelinSpacing.pageHorizontal)
                        .padding(.top, 8)
                        .padding(.bottom, 160)
                    }
                    .scrollIndicators(.hidden)
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: viewModel.messages.count) { _, _ in
                        if let last = viewModel.messages.last {
                            withAnimation(.easeOut(duration: 0.25)) {
                                proxy.scrollTo(last.id, anchor: .bottom)
                            }
                        }
                    }
                }
            }

            composerBar
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private func statusBanner(_ message: String) -> some View {
        Text(message)
            .font(.system(size: 13))
            .foregroundStyle(KelinColor.accentWarm)
            .padding(KelinSpacing.standard)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KelinColor.surfaceSecondary.opacity(0.9))
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
    }

    private var header: some View {
        ZStack {
            Text(String(localized: "技能自测"))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: 8) {
                Button(action: onBack) {
                    HStack(spacing: 2) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                        Text(String(localized: "传授"))
                            .font(.system(size: 15))
                    }
                    .foregroundStyle(KelinColor.textSecondary)
                    .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                }
                .buttonStyle(.plain)

                Spacer(minLength: 0)

                Button(action: onFinish) {
                    Text(String(localized: "完成自测"))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(KelinColor.accent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(KelinColor.accentSurface.opacity(0.7))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: 56)
        .background(KelinColor.backgroundBase.opacity(0.8))
        .shadow(color: .black.opacity(0.25), radius: 4, y: 1)
    }

    private var sandboxBanner: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: KelinSpacing.compact) {
                Circle()
                    .fill(KelinColor.accentSurface)
                    .frame(width: 28, height: 28)
                    .overlay {
                        Image(systemName: "flask")
                            .font(.system(size: 14))
                            .foregroundStyle(KelinColor.accentCold)
                    }
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(String(localized: "模拟推演沙盒"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(KelinColor.textPrimary)
                        Spacer(minLength: 8)
                        Text(String(localized: "草稿生效中"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(KelinColor.accentWarm)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(KelinColor.surfaceSecondary)
                            .clipShape(Capsule())
                    }
                    Text(
                        String(
                            localized: "当前仅依你刚才填写的关键词与详细描述作答，不计入正式问答历史与积分。"
                        )
                    )
                    .font(.system(size: 13))
                    .foregroundStyle(KelinColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                    FlowLayout(spacing: 6) {
                        metaChip(
                            String(localized: "匹配关键词 \(context.keywordCount)个"),
                            foreground: KelinColor.accentCold
                        )
                        metaChip(
                            String(localized: "详细描述 \(context.descriptionCharCount)字"),
                            foreground: KelinColor.textSecondary
                        )
                        metaChip(context.visibilityLabel, foreground: KelinColor.textSecondary)
                    }
                    .padding(.top, 4)
                }
            }
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
    }

    private func metaChip(_ title: String, foreground: Color) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(foreground)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(KelinColor.surfaceSecondary)
            .clipShape(Capsule())
    }

    @ViewBuilder
    private func messageView(_ message: CraftSelfTestMessage) -> some View {
        switch message {
        case let .greeting(spiritName, prompts):
            greetingBlock(spiritName: spiritName, prompts: prompts)
        case let .userPrompt(label, text, hitSummary, edgeTag):
            userBubble(label: label, text: text, hitSummary: hitSummary, edgeTag: edgeTag)
        case let .userLive(_, text):
            userBubble(
                label: String(localized: "你 (模拟提问)"),
                text: text,
                hitSummary: nil,
                edgeTag: nil
            )
        case let .spiritMatched(spiritName, skillTitle, matchTitle, body, footnote, showFeedback):
            spiritMatchedBlock(
                spiritName: spiritName,
                skillTitle: skillTitle,
                matchTitle: matchTitle,
                body: body,
                footnote: footnote,
                showFeedback: showFeedback,
                messageKey: message.id
            )
        case let .spiritFallback(spiritName, body, tip):
            spiritFallbackBlock(spiritName: spiritName, body: body, tip: tip)
        case let .spiritReply(spiritName, body):
            spiritReplyBlock(spiritName: spiritName, body: body)
        }
    }

    private func greetingBlock(spiritName: String, prompts: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Circle()
                    .fill(KelinColor.accentCold)
                    .frame(width: 8, height: 8)
                Text(spiritName)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.accentCold)
                Text(String(localized: "· 技能推演中"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
            }
            .padding(.horizontal, 4)

            Text(
                String(
                    localized: "我已经记下了找我的词。你可以试着问我一句，看看我能不能接住、以及答得准不准。"
                )
            )
            .font(.system(size: 15))
            .foregroundStyle(KelinColor.textPrimary)
            .padding(KelinSpacing.standard)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KelinColor.surfacePrimary)
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: 4,
                    bottomLeadingRadius: KelinRadius.standard,
                    bottomTrailingRadius: KelinRadius.standard,
                    topTrailingRadius: KelinRadius.standard
                )
            )
            .shadow(color: .black.opacity(0.12), radius: 4, y: 1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.trailing, 32)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(KelinColor.accent)
                    Text(String(localized: "快速测试预设提问:"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary)
                }
                .padding(.horizontal, 4)
                FlowLayout(spacing: 6) {
                    ForEach(prompts, id: \.self) { prompt in
                        Button {
                            inputText = prompt
                            isInputFocused = true
                        } label: {
                            Text(prompt)
                                .font(.system(size: 13))
                                .foregroundStyle(KelinColor.textPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(KelinColor.surfaceSecondary)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func userBubble(label: String, text: String, hitSummary: String?, edgeTag: String?) -> some View {
        VStack(alignment: .trailing, spacing: 6) {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(KelinColor.textSecondary)
                .padding(.trailing, 4)

            VStack(alignment: .leading, spacing: 8) {
                Text(text)
                    .font(.system(size: 15))
                    .foregroundStyle(KelinColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                if let hitSummary {
                    HStack(spacing: 4) {
                        Image(systemName: "scope")
                            .font(.system(size: 12))
                        Text(hitSummary)
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.accentCold.opacity(0.9))
                    .padding(.top, 4)
                }
                if let edgeTag {
                    HStack(spacing: 4) {
                        Image(systemName: "questionmark.circle")
                            .font(.system(size: 11))
                        Text(edgeTag)
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.accentWarm.opacity(0.9))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .padding(KelinSpacing.standard)
            .background(KelinColor.accentSurface)
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: KelinRadius.standard,
                    bottomLeadingRadius: KelinRadius.standard,
                    bottomTrailingRadius: 4,
                    topTrailingRadius: KelinRadius.standard
                )
            )
            .shadow(color: .black.opacity(0.12), radius: 4, y: 1)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.leading, 40)
        }
    }

    private func spiritMatchedBlock(
        spiritName: String,
        skillTitle: String,
        matchTitle: String,
        body: String,
        footnote: String,
        showFeedback: Bool,
        messageKey: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(KelinColor.accent)
                    .frame(width: 8, height: 8)
                Text(String(localized: "\(spiritName) 为你解答"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textPrimary)
                Text("· \(skillTitle)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.accent)
            }
            .padding(.horizontal, 4)

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 14))
                    Text(matchTitle)
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(KelinColor.accentCold)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(KelinColor.surfaceSecondary)
                .clipShape(Capsule())

                Text(body)
                    .font(.system(size: 15))
                    .foregroundStyle(KelinColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lightbulb.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(KelinColor.accentWarm)
                    Text(footnote)
                        .font(.system(size: 13))
                        .foregroundStyle(KelinColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(KelinColor.surfaceSecondary.opacity(0.7))
                .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))

                if showFeedback {
                    HStack {
                        Text(String(localized: "效果如何？"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(KelinColor.textSecondary)
                        Spacer(minLength: 8)
                        HStack(spacing: 6) {
                            let satisfied = satisfiedKeys.contains(messageKey)
                            Button {
                                satisfiedKeys.insert(messageKey)
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: satisfied ? "checkmark" : "hand.thumbsup")
                                        .font(.system(size: 12))
                                    Text(satisfied ? String(localized: "已记录满意") : String(localized: "词句满意"))
                                        .font(.system(size: 13))
                                }
                                .foregroundStyle(KelinColor.textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(satisfied ? KelinColor.accent : KelinColor.surfaceSecondary)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)

                            Button(action: onTuneDescription) {
                                HStack(spacing: 4) {
                                    Image(systemName: "slider.horizontal.3")
                                        .font(.system(size: 12))
                                    Text(String(localized: "微调描述"))
                                        .font(.system(size: 13))
                                }
                                .foregroundStyle(KelinColor.accent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(KelinColor.surfaceSecondary)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(KelinSpacing.standard)
            .background(KelinColor.surfacePrimary)
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: 4,
                    bottomLeadingRadius: KelinRadius.standard,
                    bottomTrailingRadius: KelinRadius.standard,
                    topTrailingRadius: KelinRadius.standard
                )
            )
            .shadow(color: .black.opacity(0.16), radius: 6, y: 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func spiritFallbackBlock(spiritName: String, body: String, tip: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(KelinColor.accentCold)
                    .frame(width: 8, height: 8)
                Text(spiritName)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textPrimary)
            }
            .padding(.horizontal, 4)

            VStack(alignment: .leading, spacing: 10) {
                Text(body)
                    .font(.system(size: 15))
                    .foregroundStyle(KelinColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "wand.and.stars")
                        .font(.system(size: 14))
                        .foregroundStyle(KelinColor.accentCold)
                    Text(tip)
                        .font(.system(size: 13))
                        .foregroundStyle(KelinColor.accentCold)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(KelinColor.accentSurface.opacity(0.4))
                .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            }
            .padding(KelinSpacing.standard)
            .background(KelinColor.surfacePrimary)
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: 4,
                    bottomLeadingRadius: KelinRadius.standard,
                    bottomTrailingRadius: KelinRadius.standard,
                    topTrailingRadius: KelinRadius.standard
                )
            )
            .shadow(color: .black.opacity(0.12), radius: 4, y: 1)
            .padding(.trailing, 24)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func spiritReplyBlock(spiritName: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(KelinColor.accent)
                    .frame(width: 8, height: 8)
                Text(String(localized: "\(spiritName) 为你解答"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textPrimary)
            }
            .padding(.horizontal, 4)

            Text(body)
                .font(.system(size: 15))
                .foregroundStyle(KelinColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(KelinSpacing.standard)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(KelinColor.surfacePrimary)
                .clipShape(
                    UnevenRoundedRectangle(
                        topLeadingRadius: 4,
                        bottomLeadingRadius: KelinRadius.standard,
                        bottomTrailingRadius: KelinRadius.standard,
                        topTrailingRadius: KelinRadius.standard
                    )
                )
                .shadow(color: .black.opacity(0.12), radius: 4, y: 1)
                .padding(.trailing, 32)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var composerBar: some View {
        VStack(spacing: 0) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(viewModel.canSend ? KelinColor.success : KelinColor.textSecondary)
                        .frame(width: 6, height: 6)
                    Text(
                        viewModel.isStarting
                            ? String(localized: "正在准备自测…")
                            : viewModel.isSending
                                ? String(localized: "推演中…")
                                : String(localized: "推演引擎就绪")
                    )
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary)
                }
                Spacer(minLength: 0)
                Button {
                    satisfiedKeys.removeAll()
                    Task { await viewModel.resetConversation() }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 13))
                        Text(String(localized: "清空重测"))
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundStyle(KelinColor.textSecondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, KelinSpacing.pageHorizontal)
            .padding(.bottom, 8)

            HStack(alignment: .bottom, spacing: KelinSpacing.compact) {
                HStack(spacing: 8) {
                    Image(systemName: "bubble.left")
                        .font(.system(size: 18))
                        .foregroundStyle(KelinColor.textSecondary)
                    TextField(
                        String(localized: "输入模拟问题测试匹配效果..."),
                        text: $inputText,
                        axis: .vertical
                    )
                    .font(.system(size: 15))
                    .foregroundStyle(KelinColor.textPrimary)
                    .lineLimit(1...4)
                    .focused($isInputFocused)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(minHeight: 44)
                .background(KelinColor.surfaceSecondary)
                .clipShape(Capsule())

                Button(action: sendTest) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                        .frame(width: 44, height: 44)
                        .background(KelinColor.accent)
                        .clipShape(Circle())
                        .shadow(color: KelinColor.accent.opacity(0.3), radius: 6, y: 2)
                }
                .buttonStyle(.plain)
                .disabled(
                    inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        || !viewModel.canSend
                )
            }
            .padding(.horizontal, KelinSpacing.pageHorizontal)
            .padding(.bottom, KelinSpacing.standard)
        }
        .background(KelinColor.backgroundBase.opacity(0.95))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.black.opacity(0.35))
                .frame(height: 1)
        }
    }

    private func sendTest() {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, viewModel.canSend else { return }
        inputText = ""
        isInputFocused = false
        Task {
            await viewModel.sendTurn(trimmed)
        }
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal: proposal, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, frame) in result.frames.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size)
            )
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var frames: [CGRect] = []

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }

        return (CGSize(width: maxWidth, height: y + rowHeight), frames)
    }
}

#Preview("技能自测") {
    let detail = CraftBoard.sample.skillDetail(id: "rain-light")!
    let context = CraftSelfTestContext.from(detail: detail, usesRemoteSelfTest: false)
    CraftSelfTestView(
        context: context,
        viewModel: CraftSelfTestViewModel(
            context: context,
            craftService: MockCraftService(),
            isOffline: false
        ),
        onBack: {},
        onFinish: {},
        onTuneDescription: {}
    )
}
