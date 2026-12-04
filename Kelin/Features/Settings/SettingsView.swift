import SwiftUI
import UIKit

struct SettingsView: View {
    @Bindable var viewModel: SettingsViewModel
    let onBack: () -> Void
    let onFriends: () -> Void
    let onMemory: () -> Void
    let onFeedback: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            if viewModel.isOffline {
                offlineBanner
            }
            if let bannerMessage = viewModel.bannerMessage {
                Text(bannerMessage)
                    .kelinTypography(KelinTypography.label, color: KelinColor.accentWarm)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)
                    .accessibilityLabel(bannerMessage)
            } else if !viewModel.usesRemoteSettingsAPI {
                Text(String(localized: "设置接口尚未开通，这一页先按稿展示"))
                    .kelinTypography(KelinTypography.label, color: KelinColor.accentWarm)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)
                    .accessibilityLabel(String(localized: "设置接口尚未开通，这一页先按稿展示"))
            }

            ScrollView {
                VStack(alignment: .leading, spacing: KelinSpacing.section) {
                    group(title: SettingsPresentationRules.socialGroupTitle()) {
                        toggleRow(
                            title: SettingsPresentationRules.visitTitle(),
                            isOn: viewModel.visitOn,
                            set: viewModel.setVisitOn
                        )
                        rowDivider()
                        navigationRow(
                            title: SettingsPresentationRules.friendsTitle(),
                            value: "\(viewModel.friendCount)",
                            action: onFriends
                        )
                    }

                    group(title: SettingsPresentationRules.dataGroupTitle()) {
                        navigationRow(
                            title: SettingsPresentationRules.memoryCenterTitle(),
                            action: onMemory
                        )
                        rowDivider()
                        navigationRow(
                            title: SettingsPresentationRules.clearAllTitle(),
                            titleColor: KelinColor.textSecondary
                        ) {
                            viewModel.pendingDanger = .clearAllMemories
                        }
                        rowDivider()
                        navigationRow(
                            title: SettingsPresentationRules.deleteAccountTitle(),
                            titleColor: KelinColor.danger
                        ) {
                            viewModel.pendingDanger = .deleteAccount
                        }
                    }

                    group(title: SettingsPresentationRules.aboutGroupTitle()) {
                        navigationRow(title: SettingsPresentationRules.feedbackTitle(), action: onFeedback)
                        rowDivider()
                        navigationRow(title: SettingsPresentationRules.userAgreementTitle()) {
                            viewModel.presentedSheet = .legal(.userAgreement)
                        }
                        rowDivider()
                        navigationRow(title: SettingsPresentationRules.privacyPolicyTitle()) {
                            viewModel.presentedSheet = .legal(.privacyPolicy)
                        }
                        rowDivider()
                        staticRow(
                            title: SettingsPresentationRules.versionTitle(),
                            value: viewModel.appVersion
                        )
                    }

                    Text(SettingsPresentationRules.footerCopy())
                        .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary.opacity(0.6))
                        .frame(maxWidth: .infinity)
                        .padding(.top, KelinSpacing.small)
                        .padding(.bottom, KelinSpacing.standard)
                        .accessibilityLabel(SettingsPresentationRules.footerCopy())

                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, KelinSpacing.small)
                .padding(.bottom, KelinSpacing.largeSection)
            }
            .scrollIndicators(.hidden)
        }
        .background { pageBackground }
        .safeAreaPadding(.bottom, KelinSpacing.small)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .alert(
            viewModel.pendingDanger.map(SettingsPresentationRules.confirmTitle(for:)) ?? "",
            isPresented: $viewModel.showsDangerConfirm
        ) {
            Button(String(localized: "取消"), role: .cancel) {}
            Button(
                viewModel.pendingDanger.map(SettingsPresentationRules.confirmAction(for:)) ?? "",
                role: .destructive
            ) {
                viewModel.confirmDanger()
            }
        } message: {
            Text(viewModel.pendingDanger.map(SettingsPresentationRules.confirmMessage(for:)) ?? "")
        }
        .alert(
            ErrorCopy.app(.permissionDenied(viewModel.pendingPermission ?? .location)).title,
            isPresented: $viewModel.showsPermissionHelp
        ) {
            Button(SettingsPresentationRules.laterTitle(), role: .cancel) {}
            Button(SettingsPresentationRules.goSettingsTitle()) {
                openSystemSettings()
            }
        } message: {
            Text(ErrorCopy.app(.permissionDenied(viewModel.pendingPermission ?? .location)).message)
        }
        .sheet(item: $viewModel.presentedSheet) { sheet in
            switch sheet {
            case let .legal(kind):
                ConsentDocumentSheet(kind: kind) {
                    viewModel.presentedSheet = nil
                }
            }
        }
    }

    private var header: some View {
        KelinPageHeader(
            title: SettingsPresentationRules.screenTitle(),
            backTitle: String(localized: "房间"),
            onBack: onBack
        )
    }

    private func rowDivider() -> some View {
        Rectangle()
            .fill(Color.white.opacity(SettingsLayout.dividerOpacity))
            .frame(height: 1)
            .padding(.leading, KelinSpacing.standard)
            .accessibilityHidden(true)
    }

    private func group<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: KelinSpacing.compact) {
            Text(title)
                .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                .padding(.horizontal, KelinSpacing.standard)

            VStack(spacing: 0) {
                content()
            }
            .background(KelinColor.surfacePrimary)
            .clipShape(RoundedRectangle(cornerRadius: SettingsLayout.groupRadius, style: .continuous))
        }
    }

    private func navigationRow(
        title: String,
        value: String? = nil,
        titleColor: Color = KelinColor.textPrimary,
        action: @escaping () -> Void
    ) -> some View {
        KelinListRow(
            title: title,
            titleColor: titleColor,
            value: value,
            showsChevron: true,
            minHeight: SettingsLayout.rowHeight,
            action: action
        )
    }

    private func staticRow(title: String, value: String, monospaced: Bool = false) -> some View {
        KelinListRow(title: title, minHeight: SettingsLayout.rowHeight) {
            Text(value)
                .font(monospaced ? .system(size: 13, design: .monospaced) : KelinTypography.secondary.font)
                .foregroundStyle(KelinColor.textSecondary)
                .tracking(monospaced ? 1.0 : 0)
        }
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }

    private func toggleRow(title: String, isOn: Bool, set: @escaping (Bool) -> Void) -> some View {
        KelinListRow(title: title, minHeight: SettingsLayout.rowHeight) {
            Toggle("", isOn: Binding(get: { isOn }, set: set))
                .labelsHidden()
                .tint(KelinColor.accent)
                .accessibilityLabel(title)
                .accessibilityValue(isOn ? String(localized: "开") : String(localized: "关"))
        }
    }

    private var offlineBanner: some View {
        Text(String(localized: "连不上，房间还在"))
            .kelinTypography(KelinTypography.label, color: KelinColor.accentWarm)
            .frame(maxWidth: .infinity)
            .padding(.vertical, KelinSpacing.small)
            .background(KelinColor.surfaceSecondary.opacity(0.72))
    }

    private var pageBackground: some View {
        KelinColor.backgroundBase
            .ignoresSafeArea()
            .overlay {
                RadialGradient(
                    colors: [KelinColor.backgroundCenter, KelinColor.backgroundBase],
                    center: UnitPoint(x: 0.5, y: 0.28),
                    startRadius: 0,
                    endRadius: 460
                )
                .ignoresSafeArea()
            }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

extension SettingsSheet: Identifiable {
    var id: String {
        switch self {
        case let .legal(kind):
            kind.rawValue
        }
    }
}

#Preview("设置稿") {
    SettingsView(
        viewModel: SettingsViewModel(
            spiritName: SettingsDraftFixtures.sampleName,
            spiritID: SettingsDraftFixtures.sampleSpiritID,
            inviteCode: SettingsDraftFixtures.sampleInviteCode,
            preferences: SettingsDraftFixtures.defaultPreferences,
            friendCount: SettingsDraftFixtures.sampleFriendCount,
            isOffline: false
        ),
        onBack: {},
        onFriends: {},
        onMemory: {},
        onFeedback: {}
    )
}
