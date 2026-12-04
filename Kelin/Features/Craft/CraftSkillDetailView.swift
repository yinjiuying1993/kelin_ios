import SwiftUI

struct CraftSkillDetailView: View {
    @Bindable var viewModel: CraftSkillDetailViewModel
    let spiritName: String
    let onBack: () -> Void
    let onSelfTest: (CraftSelfTestContext) -> Void
    let onDeleted: () -> Void

    @State private var showsAddKeyword = false
    @State private var newKeyword = ""
    @State private var showsDeleteConfirm = false

    private var content: CraftSkillDetailContent {
        viewModel.content!
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: KelinSpacing.standard) {
                    if let message = viewModel.mutationErrorMessage {
                        mutationBanner(message)
                    }
                    identityCard
                    pointsCard
                    ownerScopeBar
                    keywordsSection
                    teachingSection
                    if content.referencePath != nil || !viewModel.referenceLinksText.isEmpty {
                        referenceSection
                    }
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, KelinSpacing.standard)
                .padding(.bottom, KelinSpacing.standard)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)

            actionBlock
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
        .kelinDismissKeyboardOnTap()
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .alert(String(localized: "添加关键词"), isPresented: $showsAddKeyword) {
            TextField(String(localized: "如：路面积水"), text: $newKeyword)
            Button(String(localized: "添加")) {
                let trimmed = newKeyword.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                viewModel.keywords.append(trimmed)
                newKeyword = ""
            }
            Button(String(localized: "取消"), role: .cancel) {
                newKeyword = ""
            }
        }
        .alert(String(localized: "删除这门本事？"), isPresented: $showsDeleteConfirm) {
            Button(String(localized: "删除"), role: .destructive) {
                Task { await viewModel.delete(onDeleted: onDeleted) }
            }
            Button(String(localized: "取消"), role: .cancel) {}
        } message: {
            Text(String(localized: "删掉后，新的问题不再找到它。已经帮过的次数还留着。"))
        }
    }

    private func mutationBanner(_ message: String) -> some View {
        Text(message)
            .kelinFont(KelinTypography.secondary)
            .foregroundStyle(KelinColor.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(KelinSpacing.compact)
            .background(KelinColor.surfaceSecondary)
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
    }

    private var header: some View {
        KelinPageHeader(
            title: String(localized: "技能详情"),
            backTitle: String(localized: "传艺"),
            onBack: onBack
        ) {
            HStack(spacing: 12) {
                Button {
                    Task { await viewModel.toggleVisibility() }
                } label: {
                    Text(viewModel.isPublic ? String(localized: "收回秘传") : String(localized: "放归公域"))
                        .kelinFont(KelinTypography.secondary)
                        .foregroundStyle(KelinColor.textSecondary)
                        .frame(minHeight: KelinSize.minimumTouchTarget)
                }
                .buttonStyle(.plain)
                .disabled(!viewModel.canMutate)
                .accessibilityLabel(
                    viewModel.isPublic
                        ? String(localized: "收回秘传，设为私密")
                        : String(localized: "放归公域，设为公开")
                )

                Button {
                    showsDeleteConfirm = true
                } label: {
                    Text(String(localized: "删除"))
                        .kelinFont(KelinTypography.secondary)
                        .foregroundStyle(KelinColor.danger)
                        .frame(minHeight: KelinSize.minimumTouchTarget)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "删除这门本事"))
            }
        }
        .background(KelinColor.backgroundBase.opacity(0.92))
    }

    private var identityCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 8) {
                    if viewModel.isPublic {
                        statusChip(
                            String(localized: "已公开"),
                            dotColor: KelinColor.accentWarm,
                            foreground: KelinColor.accent,
                            background: KelinColor.accentSurface
                        )
                    } else {
                        statusChip(
                            String(localized: "未公开"),
                            dotColor: KelinColor.textSecondary,
                            foreground: KelinColor.textSecondary,
                            background: KelinColor.surfaceSecondary
                        )
                    }
                    Text(content.skill.rankTitle)
                        .kelinFont(KelinTypography.label)
                        .foregroundStyle(KelinColor.accentWarm)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color(red: 41 / 255, green: 37 / 255, blue: 0))
                        .clipShape(Capsule())
                }
                Spacer(minLength: 8)
                Text(String(localized: "编号 · \(content.skillCode)"))
                    .kelinFont(KelinTypography.secondary)
                    .foregroundStyle(KelinColor.textSecondary)
            }

            HStack(alignment: .center) {
                HStack(spacing: 8) {
                    TextField(String(localized: "本事名称"), text: $viewModel.title)
                        .kelinFont(KelinTypography.largeTitle)
                        .foregroundStyle(KelinColor.textPrimary)
                        .textSelection(.enabled)
                        .lineLimit(2)
                    Image(systemName: "pencil")
                        .font(.system(size: 16))
                        .foregroundStyle(KelinColor.textSecondary)
                        .accessibilityHidden(true)
                }
                Spacer(minLength: 8)
                Image(systemName: "sparkles")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(KelinColor.accent.opacity(0.85))
            }

            if !content.resonanceQuote.isEmpty {
                Text("「\(content.resonanceQuote)」")
                    .kelinFont(KelinTypography.body)
                    .foregroundStyle(KelinColor.textSecondary)
                    .italic()
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var pointsCard: some View {
        VStack(alignment: .leading, spacing: KelinSpacing.standard) {
            HStack(alignment: .firstTextBaseline) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(content.skill.points)")
                        .kelinFont(KelinTypography.largeTitle)
                        .foregroundStyle(KelinColor.textPrimary)
                    Text(String(localized: "艺力积分"))
                        .kelinFont(KelinTypography.secondary)
                        .foregroundStyle(KelinColor.textSecondary)
                }
                Spacer(minLength: 8)
                Text(String(localized: "下阶段：\(content.nextRankTitle) (差 \(content.skill.pointsToNextRank))"))
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(KelinColor.accentWarm)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(KelinColor.accentSurface)
                    .clipShape(Capsule())
                    .fixedSize(horizontal: true, vertical: false)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(KelinColor.surfaceSecondary)
                    Capsule()
                        .fill(KelinColor.accent)
                        .frame(width: max(4, proxy.size.width * content.rankProgress))
                        .shadow(color: KelinColor.accent.opacity(0.45), radius: 6)
                }
            }
            .frame(height: 8)

            HStack {
                Text(String(localized: "\(content.previousRankLabel) (0)"))
                Spacer(minLength: 8)
                Text(String(localized: "最近传艺 \(content.skill.lastTaught)"))
                    .foregroundStyle(KelinColor.accentCold.opacity(0.9))
                Spacer(minLength: 8)
                Text(String(localized: "\(content.nextRankTitle) (\(content.nextRankPoints))"))
            }
            .kelinFont(KelinTypography.label)
            .foregroundStyle(KelinColor.textSecondary)
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var ownerScopeBar: some View {
        HStack {
            HStack(spacing: 6) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 14))
                Text(String(localized: "只给主人看 · 传艺秘卷"))
                    .kelinFont(KelinTypography.label)
            }
            .foregroundStyle(KelinColor.accent)
            Spacer(minLength: 8)
            Text(String(localized: "私密心流"))
                .kelinFont(KelinTypography.label)
                .foregroundStyle(KelinColor.textSecondary)
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }

    private var keywordsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(String(localized: "关键词"))
                    .kelinFont(KelinTypography.cardTitle)
                    .foregroundStyle(KelinColor.textPrimary)
                Spacer(minLength: 8)
                Text(String(localized: "\(viewModel.keywords.count) 个已挂载"))
                    .kelinFont(KelinTypography.secondary)
                    .foregroundStyle(KelinColor.textSecondary)
            }
            Text(String(localized: "当灵体听到相似情境提问时，将触发此心法："))
                .kelinFont(KelinTypography.secondary)
                .foregroundStyle(KelinColor.textSecondary)

            FlowLayout(spacing: 8) {
                ForEach(viewModel.keywords, id: \.self) { keyword in
                    keywordChip(keyword)
                }
                Button {
                    showsAddKeyword = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .semibold))
                        Text(String(localized: "添加关键词"))
                            .kelinFont(KelinTypography.secondary)
                    }
                    .foregroundStyle(KelinColor.accent)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(KelinColor.surfaceSecondary)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var teachingSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 8) {
                    Text(String(localized: "传艺心诀"))
                        .kelinFont(KelinTypography.cardTitle)
                        .foregroundStyle(KelinColor.textPrimary)
                    Text(String(localized: "可自由增删细节"))
                        .kelinFont(KelinTypography.label)
                        .foregroundStyle(KelinColor.textSecondary)
                }
                Spacer(minLength: 8)
                Text(String(localized: "\(viewModel.teachingNotes.trimmingCharacters(in: .whitespacesAndNewlines).count) 字"))
                    .kelinFont(KelinTypography.secondary)
                    .foregroundStyle(KelinColor.accent)
            }

            CraftMultilineTextField(
                text: $viewModel.teachingNotes,
                placeholder: String(localized: "在此输入灵体感知此法时的核心思路..."),
                minHeight: 120
            )
            .padding(12)
            .background(KelinColor.backgroundBase)
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var referenceSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(String(localized: "参考来源"))
                    .kelinFont(KelinTypography.cardTitle)
                    .foregroundStyle(KelinColor.textPrimary)
                Spacer(minLength: 8)
                Text(String(localized: "灵修底本"))
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(KelinColor.textSecondary)
            }

            HStack(spacing: 10) {
                Circle()
                    .fill(KelinColor.accentSurface)
                    .frame(width: 32, height: 32)
                    .overlay {
                        Image(systemName: "book.closed")
                            .font(.system(size: 16))
                            .foregroundStyle(KelinColor.accent)
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(content.referencePath ?? "")
                        .kelinFont(KelinTypography.body)
                        .foregroundStyle(KelinColor.textPrimary)
                        .lineLimit(1)
                    if let subtitle = content.referenceSubtitle {
                        Text(subtitle)
                            .kelinFont(KelinTypography.label)
                            .foregroundStyle(KelinColor.textSecondary)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.forward")
                    .font(.system(size: 16))
                    .foregroundStyle(KelinColor.textSecondary)
            }
            .padding(12)
            .background(KelinColor.surfaceSecondary)
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var actionBlock: some View {
        HStack(spacing: 12) {
            Button {
                guard let context = viewModel.selfTestContext(spiritName: spiritName) else { return }
                onSelfTest(context)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "flask")
                        .font(.system(size: 16, weight: .medium))
                    Text(String(localized: "自测效果"))
                        .kelinFont(KelinTypography.body)
                }
                .foregroundStyle(KelinColor.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: KelinSize.primaryButtonHeight)
                .background(KelinColor.surfaceSecondary)
                .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            }
            .buttonStyle(.plain)
            .containerRelativeFrame(.horizontal, count: 12, span: 7, spacing: 12)

            Button {
                Task { await viewModel.save() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: viewModel.saveAcknowledged ? "checkmark.circle.fill" : "checkmark")
                        .font(.system(size: 16, weight: .semibold))
                    Text(viewModel.saveAcknowledged ? String(localized: "已同步至灵体") : String(localized: "保存修改"))
                        .kelinFont(KelinTypography.body)
                }
                .foregroundStyle(KelinColor.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: KelinSize.primaryButtonHeight)
                .background(viewModel.saveAcknowledged ? KelinColor.accentSurface : KelinColor.accent)
                .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(!viewModel.canMutate)
            .containerRelativeFrame(.horizontal, count: 12, span: 5, spacing: 12)
        }
    }

    private func statusChip(
        _ title: String,
        dotColor: Color,
        foreground: Color,
        background: Color
    ) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
            Text(title)
                .kelinFont(KelinTypography.label)
        }
        .foregroundStyle(foreground)
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .background(background)
        .clipShape(Capsule())
    }

    private func keywordChip(_ keyword: String) -> some View {
        HStack(spacing: 4) {
            Text("# \(keyword)")
                .kelinFont(KelinTypography.secondary)
                .foregroundStyle(KelinColor.textPrimary)
            Button {
                viewModel.keywords.removeAll { $0 == keyword }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(KelinColor.textSecondary)
                    .frame(width: 20, height: 20)
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 12)
        .padding(.trailing, 4)
        .frame(height: 32)
        .background(KelinColor.accentSurface)
        .clipShape(Capsule())
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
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

#Preview("技能详情") {
    let environment = AppEnvironment.preview
    let content = CraftBoard.sample.skillDetail(id: "rain-light")!
    CraftSkillDetailView(
        viewModel: CraftSkillDetailViewModel(
            craftID: CraftPresentationRules.parseCraftID(content.skill.id),
            prefetched: content,
            craftService: MockCraftService(),
            clientIDs: V3ClientIDStore(localStore: environment.makeLocalStore()),
            accountUserID: { UUID() },
            usesRemoteAPI: false,
            isOffline: false
        ),
        spiritName: String(localized: "雾生"),
        onBack: {},
        onSelfTest: { _ in },
        onDeleted: {}
    )
}
