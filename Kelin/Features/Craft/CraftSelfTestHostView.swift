import SwiftUI

struct CraftSelfTestHostView: View {
    @Bindable var appState: AppState
    let context: CraftSelfTestContext
    let onBack: () -> Void
    let onFinish: () -> Void
    let onTuneDescription: () -> Void

    @State private var viewModel: CraftSelfTestViewModel

    init(
        appState: AppState,
        context: CraftSelfTestContext,
        onBack: @escaping () -> Void,
        onFinish: @escaping () -> Void,
        onTuneDescription: @escaping () -> Void
    ) {
        self.appState = appState
        self.context = context
        self.onBack = onBack
        self.onFinish = onFinish
        self.onTuneDescription = onTuneDescription
        _viewModel = State(initialValue: appState.makeCraftSelfTestViewModel(context: context))
    }

    var body: some View {
        CraftSelfTestView(
            context: context,
            viewModel: viewModel,
            onBack: onBack,
            onFinish: onFinish,
            onTuneDescription: onTuneDescription
        )
        .task {
            await viewModel.bootstrapIfNeeded()
        }
        .onChange(of: appState.isOffline) { _, offline in
            viewModel.applyEnvironment(isOffline: offline)
        }
    }
}
