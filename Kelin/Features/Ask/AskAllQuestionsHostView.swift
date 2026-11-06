import SwiftUI

struct AskAllQuestionsHostView: View {
    @Bindable var appState: AppState
    let onBack: () -> Void
    let onReview: (String) -> Void
    let onOpenDetail: (String) -> Void

    @State private var viewModel: AskAllQuestionsViewModel

    init(
        appState: AppState,
        onBack: @escaping () -> Void,
        onReview: @escaping (String) -> Void,
        onOpenDetail: @escaping (String) -> Void
    ) {
        self.appState = appState
        self.onBack = onBack
        self.onReview = onReview
        self.onOpenDetail = onOpenDetail
        _viewModel = State(initialValue: appState.makeAskAllQuestionsViewModel())
    }

    var body: some View {
        AskAllQuestionsView(
            viewModel: viewModel,
            onBack: onBack,
            onReview: onReview,
            onOpenDetail: onOpenDetail
        )
        .task {
            await viewModel.loadInitial()
        }
        .onChange(of: appState.isOffline) { _, offline in
            viewModel.applyEnvironment(isOffline: offline)
        }
    }
}
