import SwiftUI

struct AskReviewHostView: View {
    @Bindable var appState: AppState
    let questionID: String
    let onBack: () -> Void
    let onFinished: () -> Void

    @State private var viewModel: AskReviewViewModel

    init(
        appState: AppState,
        questionID: String,
        onBack: @escaping () -> Void,
        onFinished: @escaping () -> Void
    ) {
        self.appState = appState
        self.questionID = questionID
        self.onBack = onBack
        self.onFinished = onFinished
        _viewModel = State(initialValue: appState.makeAskReviewViewModel(questionID: questionID))
    }

    var body: some View {
        Group {
            if let snapshot = viewModel.snapshot {
                AskReviewView(
                    viewModel: viewModel,
                    snapshot: snapshot,
                    onBack: onBack,
                    onSubmitSuccess: onFinished
                )
            } else if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(KelinColor.backgroundBase)
            } else {
                AskReviewMissingView(onBack: onBack)
            }
        }
        .task {
            await viewModel.load()
        }
        .onChange(of: appState.isOffline) { _, offline in
            viewModel.applyEnvironment(isOffline: offline)
        }
    }
}
