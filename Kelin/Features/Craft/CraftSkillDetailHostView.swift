import SwiftUI

struct CraftSkillDetailHostView: View {
    @Bindable var appState: AppState
    @Bindable var listViewModel: CraftViewModel
    let craftID: String
    let onBack: () -> Void
    let onSelfTest: (CraftSelfTestContext) -> Void
    let onDeleted: () -> Void

    @State private var viewModel: CraftSkillDetailViewModel

    init(
        appState: AppState,
        listViewModel: CraftViewModel,
        craftID: String,
        prefetched: CraftSkillDetailContent?,
        onBack: @escaping () -> Void,
        onSelfTest: @escaping (CraftSelfTestContext) -> Void,
        onDeleted: @escaping () -> Void
    ) {
        self.appState = appState
        self.listViewModel = listViewModel
        self.craftID = craftID
        self.onBack = onBack
        self.onSelfTest = onSelfTest
        self.onDeleted = onDeleted
        _viewModel = State(
            initialValue: appState.makeCraftSkillDetailViewModel(
                craftID: craftID,
                prefetched: prefetched
            )
        )
    }

    var body: some View {
        Group {
            if let content = viewModel.content {
                CraftSkillDetailView(
                    viewModel: viewModel,
                    spiritName: appState.sessionStore.snapshot?.spirit?.name ?? String(localized: "它"),
                    onBack: onBack,
                    onSelfTest: onSelfTest,
                    onDeleted: onDeleted
                )
                .onChange(of: viewModel.content) { _, updated in
                    if let updated {
                        listViewModel.cacheDetail(updated)
                    }
                }
            } else if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(KelinColor.backgroundBase)
            } else {
                CraftSkillDetailMissingHostView(onBack: onBack)
            }
        }
        .task {
            await viewModel.loadIfNeeded()
        }
        .onChange(of: appState.isOffline) { _, offline in
            viewModel.applyEnvironment(isOffline: offline)
        }
    }
}

private struct CraftSkillDetailMissingHostView: View {
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: KelinSpacing.section) {
            Text(String(localized: "找不到这门本事"))
                .font(.system(size: 17, weight: .semibold))
            Button(String(localized: "返回传艺"), action: onBack)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KelinColor.backgroundBase)
    }
}
