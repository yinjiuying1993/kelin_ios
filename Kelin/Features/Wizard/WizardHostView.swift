import SwiftUI

struct WizardHostView: View {
    @Bindable var appState: AppState
    @Bindable var router: AppRouter
    let hasSpirit: Bool
    @State private var peachViewModel: WizardPeachViewModel
    @State private var ziweiViewModel: WizardPeachViewModel
    @State private var divinationViewModel: WizardDivinationViewModel
    @State private var tarotViewModel: WizardTarotViewModel
    @State private var spiritMissingFromWrite = false

    init(appState: AppState, router: AppRouter, hasSpirit: Bool) {
        self.appState = appState
        self.router = router
        self.hasSpirit = hasSpirit
        _peachViewModel = State(initialValue: WizardPeachViewModel(service: appState.wizardService))
        _ziweiViewModel = State(
            initialValue: WizardPeachViewModel(service: appState.wizardService, kind: .ziwei)
        )
        _divinationViewModel = State(
            initialValue: WizardDivinationViewModel(service: appState.wizardService)
        )
        _tarotViewModel = State(initialValue: WizardTarotViewModel(service: appState.wizardService))
    }

    private var spiritReady: Bool {
        hasSpirit && !spiritMissingFromWrite
    }

    var body: some View {
        NavigationStack(path: $router.wizardPath) {
            WizardView(
                hasSpirit: spiritReady,
                onRoom: { router.select(.speak) },
                onCraft: { router.select(.craft) },
                onAsk: { router.select(.ask) },
                onPeach: { pushIfSpiritReady(.peach) },
                onZiwei: { pushIfSpiritReady(.ziwei) },
                onDivination: { pushIfSpiritReady(.divination) },
                onTarot: { pushIfSpiritReady(.tarot) }
            )
            .navigationDestination(for: WizardRoute.self) { route in
                if spiritReady {
                    destination(for: route)
                } else {
                    Color.clear
                        .onAppear { router.wizardPath.removeAll() }
                }
            }
        }
        .onAppear {
            guard spiritReady else {
                router.wizardPath.removeAll()
                return
            }
        }
        .onChange(of: hasSpirit) { _, ready in
            if ready {
                spiritMissingFromWrite = false
            } else {
                router.wizardPath.removeAll()
            }
        }
    }

    private func pushIfSpiritReady(_ route: WizardRoute) {
        guard spiritReady else {
            return
        }
        router.pushWizard(route)
    }

    private func handleWriteNotFound() {
        spiritMissingFromWrite = true
        router.popWizardToRoot()
        Task {
            await appState.refreshRoomIfReady()
        }
    }

    @ViewBuilder
    private func destination(for route: WizardRoute) -> some View {
        switch route {
        case .peach:
            WizardBirthChartFormView(
                viewModel: peachViewModel,
                variant: .peach,
                onBack: { router.popWizard() },
                onStart: { request in
                    router.pushWizard(.peachWaiting(request))
                },
                onOpenRecord: { id in
                    router.pushWizard(.peachResult(id))
                }
            )
        case let .peachWaiting(request):
            WizardPeachWaitingView(
                submit: { await peachViewModel.submit(request) },
                onAbandon: { peachViewModel.markAbandoned() },
                onSucceeded: { id in
                    router.replaceWizardTop(with: .peachResult(id))
                    Task { await peachViewModel.refreshAfterResult() }
                },
                onConflict: {
                    router.popWizard()
                },
                onNotFound: handleWriteNotFound
            )
        case let .peachResult(id):
            WizardPeachResultView(
                viewModel: peachViewModel,
                readingID: id,
                onBack: {
                    router.popWizard()
                    Task { await peachViewModel.refreshAfterResult() }
                }
            )
        case .ziwei:
            WizardBirthChartFormView(
                viewModel: ziweiViewModel,
                variant: .ziwei,
                onBack: { router.popWizard() },
                onStart: { request in
                    router.pushWizard(.ziweiWaiting(request))
                },
                onOpenRecord: { id in
                    router.pushWizard(.ziweiResult(id))
                }
            )
        case let .ziweiWaiting(request):
            WizardZiweiWaitingView(
                submit: { await ziweiViewModel.submit(request) },
                onAbandon: { ziweiViewModel.markAbandoned() },
                onSucceeded: { id in
                    router.replaceWizardTop(with: .ziweiResult(id))
                    Task { await ziweiViewModel.refreshAfterResult() }
                },
                onConflict: { router.popWizard() },
                onNotFound: handleWriteNotFound
            )
        case let .ziweiResult(id):
            WizardZiweiResultView(
                viewModel: ziweiViewModel,
                readingID: id,
                onBack: {
                    router.popWizard()
                    Task { await ziweiViewModel.refreshAfterResult() }
                }
            )
        case .divination:
            WizardDivinationView(
                viewModel: divinationViewModel,
                onBack: { router.popWizard() },
                onStart: { request in
                    router.pushWizard(.divinationWaiting(request))
                },
                onOpenRecord: { id in
                    router.pushWizard(.divinationResult(id))
                }
            )
                case let .divinationWaiting(request):
                    WizardDivinationWaitingView(
                        submit: { await divinationViewModel.submit(request) },
                        onAbandon: { divinationViewModel.markAbandoned() },
                        onSucceeded: { id in
                            router.replaceWizardTop(with: .divinationResult(id))
                            Task { await divinationViewModel.refreshAfterResult() }
                        },
                        onConflict: { router.popWizard() },
                        onNotFound: handleWriteNotFound
                    )
        case let .divinationResult(id):
            WizardDivinationResultView(
                viewModel: divinationViewModel,
                readingID: id,
                onBack: {
                    router.popWizard()
                    Task { await divinationViewModel.refreshAfterResult() }
                }
            )
        case .tarot:
            WizardTarotView(
                viewModel: tarotViewModel,
                onBack: { router.popWizard() },
                onStart: { request in
                    router.pushWizard(.tarotWaiting(request))
                },
                onOpenRecord: { id in
                    router.pushWizard(.tarotResult(id))
                }
            )
        case let .tarotWaiting(request):
            WizardTarotWaitingView(
                question: request.question,
                submit: { await tarotViewModel.submit(request) },
                onAbandon: { tarotViewModel.markAbandoned() },
                onSucceeded: { id in
                    router.replaceWizardTop(with: .tarotResult(id))
                    Task { await tarotViewModel.refreshAfterResult() }
                },
                onConflict: { router.popWizard() },
                onNotFound: handleWriteNotFound
            )
        case let .tarotResult(id):
            WizardTarotResultView(
                viewModel: tarotViewModel,
                readingID: id,
                onBack: {
                    router.popWizard()
                    Task { await tarotViewModel.refreshAfterResult() }
                }
            )
        }
    }
}
