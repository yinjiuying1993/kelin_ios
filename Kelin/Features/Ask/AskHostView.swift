import SwiftUI

struct AskHostView: View {
    @Bindable var appState: AppState
    @Bindable var router: AppRouter
    let hasSpirit: Bool
    @State private var askViewModel: AskViewModel

    init(appState: AppState, router: AppRouter, hasSpirit: Bool) {
        self.appState = appState
        self.router = router
        self.hasSpirit = hasSpirit
        _askViewModel = State(initialValue: appState.makeAskViewModel())
    }

    var body: some View {
        NavigationStack(path: $router.askPath) {
            Group {
                if hasSpirit {
                    AskView(
                        board: askViewModel.board,
                        isLoading: askViewModel.isLoading,
                        loadErrorMessage: askViewModel.loadErrorMessage,
                        onRetry: { Task { await askViewModel.refresh() } },
                        onRoom: { router.select(.speak) },
                        onCraft: { router.select(.craft) },
                        onReview: { router.pushAsk(.review($0.id)) },
                        onAll: { router.pushAsk(.allQuestions) },
                        onOpenDetail: { router.pushAsk(.questionDetail($0.id)) },
                        onOpenSpirit: { record in
                            if let spiritID = record.spiritID {
                                router.pushAsk(.spiritDetail(spiritID))
                                return
                            }
                            Task {
                                guard let spiritID = await appState.spiritID(forAskQuestion: record.id) else { return }
                                router.pushAsk(.spiritDetail(spiritID))
                            }
                        },
                        onAsk: { router.pushAsk(.composeQuestion) }
                    )
                } else {
                    V3SpiritRequiredView(
                        module: .ask,
                        onRoom: { router.select(.speak) },
                        onCraft: { router.select(.craft) },
                        onAsk: {}
                    )
                }
            }
            .navigationDestination(for: AskRoute.self) { route in
                if hasSpirit {
                    askDestination(route)
                } else {
                    AskSpiritGateBlockedView(onBack: { router.askPath.removeAll() })
                }
            }
        }
        .onAppear {
            guard !hasSpirit else { return }
            router.askPath.removeAll()
        }
        .onChange(of: hasSpirit) { _, spiritReady in
            guard !spiritReady else {
                Task { await askViewModel.loadInitial() }
                return
            }
            router.askPath.removeAll()
        }
        .task(id: hasSpirit) {
            guard hasSpirit else { return }
            await askViewModel.loadInitial()
        }
        .onChange(of: appState.isOffline) { _, offline in
            askViewModel.applyEnvironment(isOffline: offline)
        }
        .onChange(of: router.askPath.isEmpty) { _, isEmpty in
            guard isEmpty, hasSpirit else { return }
            Task { await askViewModel.refresh() }
        }
    }

    @ViewBuilder
    private func askDestination(_ route: AskRoute) -> some View {
        switch route {
        case .composeQuestion:
            AskQuestionView(
                onBack: { router.popAsk() },
                onSubmit: { question in
                    router.pushAsk(.matching(question))
                }
            )
        case let .matching(question):
            AskMatchingHostView(
                appState: appState,
                questionText: question,
                onMatched: { content in
                    router.askPath = [.answer(content)]
                },
                onUnmatched: { text in
                    router.askPath = [.unmatched(text)]
                },
                onBack: { router.popAsk() }
            )
        case let .answer(content):
            AskAnswerHostView(
                appState: appState,
                initialContent: content,
                onBack: { router.askPath.removeAll() },
                onReview: { router.pushAsk(.review(content.reviewRecordID)) }
            )
        case let .unmatched(question):
            AskUnmatchedView(
                question: question,
                onBack: { router.askPath.removeAll() }
            )
        case let .review(recordID):
            AskReviewHostView(
                appState: appState,
                questionID: recordID,
                onBack: { router.popAsk() },
                onFinished: { router.askPath.removeAll() }
            )
        case .allQuestions:
            AskAllQuestionsHostView(
                appState: appState,
                onBack: { router.popAsk() },
                onReview: { router.pushAsk(.review($0)) },
                onOpenDetail: { router.pushAsk(.questionDetail($0)) }
            )
        case let .questionDetail(recordID):
            AskQuestionDetailHostView(
                appState: appState,
                questionID: recordID,
                onBack: { router.popAsk() },
                onReview: { router.pushAsk(.review(recordID)) },
                onOpenSpirit: { router.pushAsk(.spiritDetail($0)) }
            )
        case let .spiritDetail(spiritID):
            AskSpiritDetailHostView(
                appState: appState,
                spiritID: spiritID,
                onBack: { router.popAsk() }
            )
        }
    }
}

private struct AskSpiritGateBlockedView: View {
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: KelinSpacing.section) {
            Text(String(localized: "还问不了艺"))
                .font(.system(size: 17, weight: .semibold))
            Button(String(localized: "返回"), action: onBack)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KelinColor.backgroundBase)
    }
}

struct AskReviewMissingView: View {
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: KelinSpacing.section) {
            Text(String(localized: "找不到这条问答"))
                .font(.system(size: 17, weight: .semibold))
            Button(String(localized: "返回问艺"), action: onBack)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KelinColor.backgroundBase)
    }
}
