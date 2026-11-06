import SwiftUI

struct TeachSkillView: View {
    @Bindable var viewModel: TeachSkillViewModel
    let onBack: () -> Void
    let onSelfTest: (CraftSelfTestContext) -> Void
    let onCreated: (CraftSkillDetailContent) -> Void

    @FocusState private var focusedField: TeachSkillField?

    var body: some View {
        ZStack {
            KelinColor.backgroundBase
                .ignoresSafeArea()

            VStack(spacing: 0) {
                header
                ScrollView {
                    VStack(spacing: KelinSpacing.standard) {
                        titleCard
                        keywordsCard
                        detailCard
                        linksCard
                        privacyNote
                        if let message = viewModel.submitErrorMessage {
                            submitErrorBanner(message)
                        }
                    }
                    .padding(.horizontal, KelinSpacing.pageHorizontal)
                    .padding(.top, 8)
                    .padding(.bottom, KelinSpacing.compact)
                    .frame(maxWidth: .infinity, alignment: .top)
                }
                .scrollIndicators(.hidden)
                .scrollContentBackground(.hidden)
                .scrollDismissesKeyboard(.interactively)
                bottomActionBar
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .onChange(of: viewModel.highlightedField) { _, field in
            if let field {
                focusedField = field
            }
        }
    }

    private var header: some View {
        ZStack {
            Text(String(localized: "传艺"))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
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
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: 56)
    }

    private var titleCard: some View {
        formCard(
            focused: focusedField == .title,
            invalid: viewModel.highlightedField == .title
        ) {
            HStack {
                fieldLabel(String(localized: "标题"), required: true)
                Spacer(minLength: 8)
                Text("\(viewModel.draft.title.count)/\(TeachSkillDraft.titleLimit)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
            }
            TextField(String(localized: "这门本事叫什么"), text: $viewModel.draft.title)
                .font(.system(size: 15))
                .foregroundStyle(KelinColor.textPrimary)
                .textSelection(.enabled)
                .focused($focusedField, equals: .title)
                .onChange(of: viewModel.draft.title) { _, newValue in
                    if newValue.count > TeachSkillDraft.titleLimit {
                        viewModel.draft.title = String(newValue.prefix(TeachSkillDraft.titleLimit))
                    }
                }
            hintRow(symbol: "info.circle", text: String(localized: "这门本事叫什么"))
        }
    }

    private var keywordsCard: some View {
        formCard(
            focused: focusedField == .keywords,
            invalid: viewModel.highlightedField == .keywords
        ) {
            HStack {
                fieldLabel(String(localized: "关键词"), required: true)
                Spacer(minLength: 8)
                Text(String(localized: "公开灌注 · 第七艺"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
            }
            CraftMultilineTextField(
                text: $viewModel.draft.keywords,
                placeholder: String(localized: "一行写一个，写别人提问里会出现的说法"),
                minHeight: 96,
                focusedField: $focusedField,
                focusValue: .keywords
            )
            hintRow(
                symbol: "brain.head.profile",
                text: String(localized: "问艺匹配时只看标题和这些词，不会读详细描述。写清楚会被怎么问到")
            )
        }
    }

    private var detailCard: some View {
        formCard(
            focused: focusedField == .detail,
            invalid: viewModel.highlightedField == .detail
        ) {
            HStack {
                fieldLabel(String(localized: "详细描述"), required: true)
                Spacer(minLength: 8)
                Text(String(localized: "公开灌注 · 第七艺"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
            }
            CraftMultilineTextField(
                text: $viewModel.draft.detail,
                placeholder: String(localized: "写清怎么做，以及做到什么算对"),
                minHeight: 120,
                focusedField: $focusedField,
                focusValue: .detail
            )
            hintRow(symbol: "lightbulb", text: String(localized: "写清怎么做，以及做到什么算对"))
        }
    }

    private var linksCard: some View {
        formCard(
            focused: focusedField == .links,
            invalid: viewModel.highlightedField == .links
        ) {
            HStack {
                fieldLabel(String(localized: "参考链接"), required: false)
                Spacer(minLength: 8)
                Image(systemName: "link")
                    .font(.system(size: 16))
                    .foregroundStyle(KelinColor.textSecondary)
            }
            CraftMultilineTextField(
                text: $viewModel.draft.referenceLinks,
                placeholder: "",
                minHeight: 72,
                usesURLKeyboard: true,
                focusedField: $focusedField,
                focusValue: .links
            )
            hintRow(symbol: "checkmark.seal", text: String(localized: "可核对的来源，没有可以不填"))
        }
    }

    private var privacyNote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "lock.fill")
                .font(.system(size: 14))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                .padding(.top, 2)
            Text(String(localized: "未提交的修改留在本页，直到离开本页才丢弃。技能默认公开，问艺时可被提问寻得。"))
                .font(.system(size: 12))
                .foregroundStyle(KelinColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }

    private func submitErrorBanner(_ message: String) -> some View {
        Text(message)
            .font(.system(size: 13))
            .foregroundStyle(KelinColor.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(KelinSpacing.compact)
            .background(KelinColor.surfaceSecondary)
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
    }

    private var bottomActionBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                Button {
                    dismissKeyboard()
                    onSelfTest(
                        CraftSelfTestContext.from(
                            draft: viewModel.draft,
                            usesRemoteSelfTest: viewModel.usesRemoteSelfTest
                        )
                    )
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "flask")
                            .font(.system(size: 16, weight: .medium))
                        Text(String(localized: "自测效果"))
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(KelinColor.textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: KelinSize.primaryButtonHeight)
                    .background(KelinColor.surfaceSecondary)
                    .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(viewModel.impartPhase != .idle)
                .containerRelativeFrame(.horizontal, count: 12, span: 7, spacing: 12)

                Button(action: runImpartFlow) {
                    HStack(spacing: 8) {
                        if viewModel.impartPhase == .teaching || viewModel.impartPhase == .recordingKeywords {
                            ProgressView()
                                .tint(KelinColor.textPrimary)
                        }
                        Text(impartButtonTitle)
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(KelinColor.textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: KelinSize.primaryButtonHeight)
                    .background(impartButtonBackground)
                    .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
                    .shadow(color: KelinColor.accent.opacity(viewModel.impartPhase == .idle ? 0.22 : 0), radius: 12, y: 4)
                }
                .buttonStyle(.plain)
                .disabled(viewModel.impartPhase != .idle)
                .containerRelativeFrame(.horizontal, count: 12, span: 5, spacing: 12)
            }

            Text(String(localized: "可先发起模拟问答自测匹配与作答效果，以便微调词句"))
                .font(.system(size: 12))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .padding(.top, 10)
        .padding(.bottom, KelinSpacing.standard)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(KelinColor.borderSubtle)
                .frame(height: 1)
        }
    }

    private var impartButtonTitle: String {
        switch viewModel.impartPhase {
        case .idle:
            String(localized: "生成本事")
        case .teaching:
            String(localized: "正在把它教会...")
        case .recordingKeywords:
            String(localized: "正在记下找它的词...")
        case .completed:
            String(localized: "已烙印入灵")
        }
    }

    private var impartButtonBackground: Color {
        switch viewModel.impartPhase {
        case .completed:
            KelinColor.accentWarm.opacity(0.85)
        default:
            KelinColor.accent
        }
    }

    private func fieldLabel(_ title: String, required: Bool) -> some View {
        HStack(spacing: 2) {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
            if required {
                Text("*")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(KelinColor.accent)
            }
        }
    }

    private func hintRow(symbol: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: 12))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.8))
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(KelinColor.textSecondary)
        }
        .padding(.top, 8)
    }

    private func formCard<Content: View>(
        focused: Bool,
        invalid: Bool,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            content()
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(focused || invalid ? KelinColor.surfaceSecondary : KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .overlay {
            if invalid {
                RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous)
                    .stroke(KelinColor.accentWarm.opacity(0.85), lineWidth: 1.5)
            }
        }
        .animation(.easeInOut(duration: 0.15), value: focused)
        .animation(.easeInOut(duration: 0.15), value: invalid)
    }

    private func dismissKeyboard() {
        focusedField = nil
    }

    private func runImpartFlow() {
        Task {
            await viewModel.submit(onSuccess: onCreated)
        }
    }
}

#Preview("传艺") {
    let environment = AppEnvironment.preview
    TeachSkillView(
        viewModel: TeachSkillViewModel(
            craftService: MockCraftService(),
            clientIDs: V3ClientIDStore(localStore: environment.makeLocalStore()),
            accountUserID: { UUID() },
            usesRemoteAPI: false,
            isOffline: false
        ),
        onBack: {},
        onSelfTest: { _ in },
        onCreated: { _ in }
    )
}
