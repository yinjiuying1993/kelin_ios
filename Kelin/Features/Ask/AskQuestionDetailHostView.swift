import SwiftUI

struct AskQuestionDetailHostView: View {
    @Bindable var appState: AppState
    let questionID: String
    let onBack: () -> Void
    let onReview: () -> Void
    let onOpenSpirit: (String, Bool) -> Void

    @State private var viewModel: AskQuestionDetailViewModel

    init(
        appState: AppState,
        questionID: String,
        onBack: @escaping () -> Void,
        onReview: @escaping () -> Void,
        onOpenSpirit: @escaping (String, Bool) -> Void
    ) {
        self.appState = appState
        self.questionID = questionID
        self.onBack = onBack
        self.onReview = onReview
        self.onOpenSpirit = onOpenSpirit
        _viewModel = State(
            initialValue: appState.makeAskQuestionDetailViewModel(questionID: questionID)
        )
    }

    var body: some View {
        Group {
            if let content = viewModel.content {
                AskQuestionDetailView(
                    content: content,
                    onBack: onBack,
                    onReview: onReview,
                    onOpenSpirit: { spiritID in
                        onOpenSpirit(spiritID, content.official)
                    }
                )
            } else if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(KelinColor.backgroundBase)
            } else {
                AskReviewMissingView(onBack: onBack)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KelinColor.backgroundBase)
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
