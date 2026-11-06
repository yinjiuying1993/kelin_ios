import SwiftUI

struct ChatHostView: View {
    @Bindable var appState: AppState
    @Bindable var router: AppRouter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    @State private var viewModel: ChatViewModel?

    var body: some View {
        Group {
            if let viewModel, let spirit = appState.sessionStore.snapshot?.spirit {
                ChatView(
                    viewModel: viewModel,
                    spiritName: spirit.name,
                    isOffline: appState.isOffline,
                    onBack: { dismiss() },
                    onOpenRoute: { route in
                        router.push(route)
                    },
                    onLostRecall: {
                        await appState.submitLostFoodRecall()
                    }
                )
            } else {
                ProgressView()
                    .kelinScreenBackground()
            }
        }
        .task {
            guard viewModel == nil else { return }
            guard let model = appState.makeChatViewModel() else { return }
            viewModel = model
            model.applyPresence(currentPresence())
            model.applyUnavailableMemories(appState.sessionStore.unavailableMemoryIDs)
            model.applyQuotas(appState.sessionStore.snapshot?.quotas ?? [])
            try? await model.restore()
        }
        .onChange(of: appState.sessionStore.snapshot?.spirit?.status) { _, _ in
            viewModel?.applyPresence(currentPresence())
        }
        .onChange(of: appState.sessionStore.snapshot?.room?.status) { _, _ in
            viewModel?.applyPresence(currentPresence())
        }
        .onChange(of: appState.sessionStore.unavailableMemoryIDs) { _, ids in
            viewModel?.applyUnavailableMemories(ids)
        }
        .onChange(of: appState.sessionStore.snapshot?.quotas) { _, quotas in
            viewModel?.applyQuotas(quotas ?? [])
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                viewModel?.handleSceneBackground()
            }
        }
    }

    private func currentPresence() -> SpiritStatus {
        guard let spirit = appState.sessionStore.snapshot?.spirit?.status else {
            return .home
        }
        return RoomRules.displayedStatus(
            room: appState.sessionStore.snapshot?.room?.status,
            spirit: spirit
        )
    }
}
