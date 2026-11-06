import SwiftUI

struct CraftRedeemHostView: View {
    @Bindable var appState: AppState
    let fallbackTreasury: CraftTreasury
    let onBack: () -> Void

    @State private var viewModel: CraftRedeemViewModel

    init(appState: AppState, fallbackTreasury: CraftTreasury, onBack: @escaping () -> Void) {
        self.appState = appState
        self.fallbackTreasury = fallbackTreasury
        self.onBack = onBack
        _viewModel = State(
            initialValue: appState.makeCraftRedeemViewModel(fallbackTreasury: fallbackTreasury)
        )
    }

    var body: some View {
        CraftRedeemView(viewModel: viewModel, onBack: onBack)
            .task {
                await viewModel.load()
            }
            .onChange(of: appState.isOffline) { _, offline in
                viewModel.applyEnvironment(isOffline: offline)
            }
    }
}
