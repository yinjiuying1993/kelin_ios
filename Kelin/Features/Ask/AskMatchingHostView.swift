import SwiftUI

struct AskMatchingHostView: View {
    @Bindable var appState: AppState
    let questionText: String
    let onMatched: (AskAnswerContent) -> Void
    let onUnmatched: (String) -> Void
    let onBack: () -> Void

    @State private var viewModel: AskMatchingViewModel

    init(
        appState: AppState,
        questionText: String,
        onMatched: @escaping (AskAnswerContent) -> Void,
        onUnmatched: @escaping (String) -> Void,
        onBack: @escaping () -> Void
    ) {
        self.appState = appState
        self.questionText = questionText
        self.onMatched = onMatched
        self.onUnmatched = onUnmatched
        self.onBack = onBack
        _viewModel = State(
            initialValue: appState.makeAskMatchingViewModel(questionText: questionText)
        )
    }

    var body: some View {
        AskMatchingView(
            context: viewModel.context,
            isRunning: viewModel.isRunning,
            errorMessage: viewModel.loadErrorMessage,
            onRetry: { Task { await viewModel.runMatch() } },
            onBack: onBack
        )
        .task {
            await viewModel.runMatch()
        }
        .onChange(of: viewModel.outcome) { _, outcome in
            guard let outcome else { return }
            switch outcome {
            case let .matched(content):
                onMatched(content)
            case let .unmatched(question):
                onUnmatched(question)
            }
        }
        .onChange(of: appState.isOffline) { _, offline in
            viewModel.applyEnvironment(isOffline: offline)
        }
    }
}
