import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

private struct OwnSpiritImageTransfer: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .image) { data in
            OwnSpiritImageTransfer(data: data)
        }
    }
}

struct OwnSpiritHostView: View {
    @Bindable var appState: AppState
    let spirit: Spirit
    let onBack: () -> Void

    @State private var viewModel: OwnSpiritViewModel

    init(appState: AppState, spirit: Spirit, onBack: @escaping () -> Void) {
        self.appState = appState
        self.spirit = spirit
        self.onBack = onBack
        _viewModel = State(initialValue: appState.makeOwnSpiritViewModel(spirit: spirit))
    }

    var body: some View {
        OwnSpiritView(viewModel: viewModel, onBack: onBack)
            .toolbar(.hidden, for: .navigationBar)
            .toolbarBackground(.hidden, for: .navigationBar)
            .navigationBarBackButtonHidden(true)
            .task {
                await viewModel.load()
            }
            .onChange(of: appState.isOffline) { _, offline in
                viewModel.applyEnvironment(isOffline: offline)
            }
    }
}

struct OwnSpiritView: View {
    @Bindable var viewModel: OwnSpiritViewModel
    let onBack: () -> Void

    @State private var photoItem: PhotosPickerItem?
    @State private var copiedInviteCode = false
    @State private var editingNickname = false
    @State private var nicknameDraft = ""
    @FocusState private var nicknameFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: KelinSpacing.section) {
                    avatarSection
                    detailCard
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, KelinSpacing.xSmall)
                .padding(.bottom, KelinSpacing.section)
            }
            .scrollIndicators(.hidden)
            .scrollContentBackground(.hidden)
            saveBar
        }
        .background(KelinColor.backgroundBase)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                if let transfer = try? await item.loadTransferable(type: OwnSpiritImageTransfer.self) {
                    viewModel.applyImageData(transfer.data)
                } else {
                    viewModel.applyImageData(Data())
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 0) {
            Button(action: onBack) {
                HStack(spacing: 2) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 22, weight: .regular))
                    Text(String(localized: "房间"))
                        .font(.system(size: 16, weight: .regular))
                }
                .foregroundStyle(KelinColor.accent)
                .frame(minHeight: KelinSize.minimumTouchTarget, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "返回房间"))
            .frame(minWidth: 72, alignment: .leading)

            Spacer(minLength: 0)

            Text(String(localized: "精灵"))
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .allowsHitTesting(false)

            Spacer(minLength: 0)

            Color.clear
                .frame(minWidth: 72, minHeight: 1)
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: SettingsLayout.headerHeight)
        .background(KelinColor.backgroundBase)
    }

    private var avatarSection: some View {
        VStack(spacing: KelinSpacing.compact) {
            PhotosPicker(selection: $photoItem, matching: .images) {
                ZStack {
                    Circle()
                        .fill(KelinColor.accent.opacity(0.2))
                        .frame(width: 124, height: 124)
                        .blur(radius: 18)

                    avatarFace
                        .frame(width: 100, height: 100)
                        .clipShape(Circle())
                        .overlay {
                            Circle().stroke(Color.white.opacity(0.12), lineWidth: 1)
                        }
                        .shadow(color: .black.opacity(0.45), radius: 16, y: 8)
                        .overlay(alignment: .bottomTrailing) {
                            Image(systemName: "pencil")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(KelinColor.textPrimary)
                                .frame(width: 24, height: 24)
                                .background(KelinColor.surfaceSecondary.opacity(0.92))
                                .clipShape(Circle())
                                .padding(6)
                        }
                }
                .frame(width: 124, height: 124)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "更换头像"))

            Text(String(localized: "点头像更换"))
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.textSecondary)

            if viewModel.showsRestoreDefault {
                Button(action: viewModel.restoreDefaultAvatar) {
                    Text(String(localized: "恢复默认"))
                        .font(.system(size: 13))
                        .foregroundStyle(KelinColor.accent)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var avatarFace: some View {
        if let image = viewModel.displayedAvatar {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            ZStack {
                KelinColor.surfaceSecondary
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [KelinColor.accent.opacity(0.45), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 36, height: 48)
                HStack(spacing: 16) {
                    Circle().fill(Color.white).frame(width: 7, height: 7)
                    Circle().fill(Color.white).frame(width: 7, height: 7)
                }
                .offset(y: -6)
            }
        }
    }

    private var detailCard: some View {
        VStack(alignment: .leading, spacing: KelinSpacing.compact) {
            Text(String(localized: "详细信息"))
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(KelinColor.textSecondary)

            detailRow(title: String(localized: "昵称")) {
                nicknameValue
            }
            divider
            detailRow(title: String(localized: "阶段")) {
                HStack(spacing: KelinSpacing.small) {
                    Circle()
                        .fill(KelinColor.accent)
                        .frame(width: 6, height: 6)
                        .opacity(reduceMotion ? 1 : 0.85)
                    Text(viewModel.stageTitle)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(KelinColor.textPrimary)
                }
            }
            divider
            detailRow(title: String(localized: "相伴天数")) {
                Text(viewModel.companionDayText)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(KelinColor.textPrimary)
            }
            divider
            detailRow(title: String(localized: "邀请码")) {
                Button(action: copyInviteCode) {
                    HStack(spacing: KelinSpacing.small) {
                        Text(viewModel.inviteCode)
                            .font(.system(size: 15, weight: .semibold, design: .monospaced))
                            .foregroundStyle(KelinColor.textPrimary)
                        Image(systemName: copiedInviteCode ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(copiedInviteCode ? KelinColor.success : KelinColor.textSecondary)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "复制邀请码"))
            }
            divider
            detailRow(title: String(localized: "帮过次数")) {
                if viewModel.isLoadingPublic {
                    Text(String(localized: "正在取资料"))
                        .font(.system(size: 15))
                        .foregroundStyle(KelinColor.textSecondary)
                } else if viewModel.publicFailed {
                    Button(action: { Task { await viewModel.load() } }) {
                        Text(String(localized: "这次没有取到。重试"))
                            .font(.system(size: 15))
                            .foregroundStyle(KelinColor.accent)
                    }
                    .buttonStyle(.plain)
                } else {
                    Text(viewModel.helpText)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(KelinColor.textPrimary)
                }
            }

            VStack(alignment: .leading, spacing: KelinSpacing.compact) {
                HStack {
                    Text(String(localized: "已公开的本事"))
                        .font(.system(size: 13))
                        .foregroundStyle(KelinColor.textSecondary)
                    Spacer()
                    if !viewModel.isLoadingPublic, !viewModel.publicFailed {
                        Text(viewModel.skillCountText)
                            .font(.system(size: 13))
                            .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                    }
                }

                if viewModel.isLoadingPublic {
                    Text(String(localized: "正在取资料"))
                        .font(.system(size: 15))
                        .foregroundStyle(KelinColor.textSecondary)
                } else if viewModel.publicFailed {
                    EmptyView()
                } else if viewModel.skills.isEmpty {
                    Text(String(localized: "还没有对外的本事"))
                        .font(.system(size: 15))
                        .foregroundStyle(KelinColor.textSecondary)
                } else {
                    ForEach(viewModel.skills) { skill in
                        skillRow(skill)
                    }
                }
            }
            .padding(.top, KelinSpacing.small)
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var nicknameValue: some View {
        HStack(spacing: 6) {
            if editingNickname {
                TextField(viewModel.originalName, text: nicknameDraftBinding)
                    .focused($nicknameFocused)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(KelinColor.textPrimary)
                    .multilineTextAlignment(.trailing)
                    .frame(minWidth: 96)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .onAppear { nicknameFocused = true }
                    .onSubmit(finishNicknameEdit)
                    .onChange(of: nicknameDraft) { _, value in
                        viewModel.commitDisplayedNickname(value)
                    }
                    .onChange(of: nicknameFocused) { _, focused in
                        if !focused {
                            finishNicknameEdit()
                        }
                    }
                Text("\(nicknameDraft.count)/\(OwnSpiritRules.nicknameLimit)")
                    .font(.system(size: 13))
                    .foregroundStyle(KelinColor.textSecondary)
            } else {
                Text(viewModel.shownName)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(KelinColor.textPrimary)
                    .lineLimit(1)
                Button(action: beginNicknameEdit) {
                    Image(systemName: "pencil")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(KelinColor.accent)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "修改昵称"))
            }
        }
    }

    private var nicknameDraftBinding: Binding<String> {
        Binding(
            get: { nicknameDraft },
            set: { nicknameDraft = $0 }
        )
    }

    private func beginNicknameEdit() {
        nicknameDraft = viewModel.shownName
        editingNickname = true
    }

    private func finishNicknameEdit() {
        guard editingNickname else { return }
        editingNickname = false
        nicknameFocused = false
        viewModel.commitDisplayedNickname(nicknameDraft)
    }

    private var divider: some View {
        Rectangle()
            .fill(KelinColor.surfaceSecondary.opacity(0.7))
            .frame(height: 1)
    }

    private func detailRow<Value: View>(title: String, @ViewBuilder value: () -> Value) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 15))
                .foregroundStyle(KelinColor.textSecondary)
            Spacer(minLength: KelinSpacing.compact)
            value()
        }
        .padding(.vertical, KelinSpacing.compact)
    }

    private func skillRow(_ skill: AskSpiritPublicSkill) -> some View {
        HStack(spacing: KelinSpacing.small) {
            Image(systemName: skill.symbol)
                .font(.system(size: 16))
                .foregroundStyle(skillTint(skill.rankTint))
                .frame(width: 18, height: 18)
            Text(skill.title)
                .font(.system(size: 15))
                .foregroundStyle(KelinColor.textPrimary)
                .lineLimit(1)
            Spacer(minLength: KelinSpacing.small)
            if !skill.rankTitle.isEmpty, skill.rankTitle != "—" {
                Text(skill.rankTitle)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(skillTint(skill.rankTint))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(KelinColor.surfaceSecondary)
                    .clipShape(Capsule())
            }
        }
        .padding(12)
        .background(KelinColor.surfaceSecondary.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
    }

    private func skillTint(_ tint: AskSpiritSkillRankTint) -> Color {
        switch tint {
        case .cold:
            KelinColor.accentCold
        case .warm:
            KelinColor.accentWarm
        case .accent:
            KelinColor.accent
        }
    }

    private var saveBar: some View {
        VStack(spacing: KelinSpacing.small) {
            if let statusMessage = viewModel.statusMessage {
                Text(statusMessage)
                    .font(.system(size: 13))
                    .foregroundStyle(viewModel.statusIsSuccess ? KelinColor.success : KelinColor.textSecondary)
            }
            Button(action: viewModel.save) {
                Text(String(localized: "保存"))
            }
            .buttonStyle(.kelinPrimary(isLoading: viewModel.isSaving))
            .disabled(!viewModel.canSave)
            .opacity(viewModel.canSave ? 1 : 0.45)
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .padding(.top, KelinSpacing.small)
        .padding(.bottom, KelinSpacing.standard)
        .background(KelinColor.backgroundBase)
    }

    private func copyInviteCode() {
        UIPasteboard.general.string = viewModel.inviteCode
        copiedInviteCode = true
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            copiedInviteCode = false
        }
    }
}
