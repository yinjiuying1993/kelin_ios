import SwiftUI

struct AskAnswerHostView: View {
    @Bindable var appState: AppState
    let initialContent: AskAnswerContent
    let onBack: () -> Void
    let onReview: () -> Void

    @State private var viewModel: AskAnswerViewModel

    init(
        appState: AppState,
        initialContent: AskAnswerContent,
        onBack: @escaping () -> Void,
        onReview: @escaping () -> Void
    ) {
        self.appState = appState
        self.initialContent = initialContent
        self.onBack = onBack
        self.onReview = onReview
        _viewModel = State(initialValue: appState.makeAskAnswerViewModel(initialContent: initialContent))
    }

    var body: some View {
        AskAnswerView(
            viewModel: viewModel,
            onBack: onBack,
            onReview: onReview
        )
        .task {
            await viewModel.bootstrapIfNeeded()
        }
        .onChange(of: appState.isOffline) { _, offline in
            viewModel.applyEnvironment(isOffline: offline)
        }
    }
}
