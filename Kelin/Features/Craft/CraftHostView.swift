import SwiftUI

struct CraftHostView: View {
    @Bindable var appState: AppState
    @Bindable var router: AppRouter
    let hasSpirit: Bool
    @State private var viewModel: CraftViewModel
    @State private var teachViewModel: TeachSkillViewModel

    init(appState: AppState, router: AppRouter, hasSpirit: Bool) {
        self.appState = appState
        self.router = router
        self.hasSpirit = hasSpirit
        _viewModel = State(initialValue: appState.makeCraftViewModel())
        _teachViewModel = State(initialValue: appState.makeTeachSkillViewModel())
    }

    var body: some View {
        NavigationStack(path: $router.craftPath) {
            Group {
                if hasSpirit {
                    CraftView(
                        board: viewModel.board,
                        isLoading: viewModel.isLoading,
                        loadError: viewModel.loadError,
                        isEmpty: viewModel.isEmpty,
                        hasMore: viewModel.hasMore,
                        spiritStageImageName: RoomRules.stageImageName(
                            roomKey: appState.sessionStore.snapshot?.room?.stageImageKey
                        ),
                        onRoom: { router.select(.speak) },
                        onAsk: { router.select(.ask) },
                        onMessages: { router.select(.messages) },
                        onRedeem: { router.pushCraft(.redeem) },
                        onTeach: { router.pushCraft(.teachSkill) },
                        onSkill: { router.pushCraft(.skillDetail($0.id)) },
                        onRetry: { Task { await viewModel.refresh() } },
                        onLoadMore: { Task { await viewModel.loadMore() } }
                    )
                } else {
                    V3SpiritRequiredView(
                        module: .craft,
                        onRoom: { router.select(.speak) },
                        onCraft: {},
                        onAsk: { router.select(.ask) },
                        onMessages: { router.select(.messages) }
                    )
                }
            }
            .navigationDestination(for: CraftRoute.self) { route in
                if hasSpirit {
                    craftDestination(route)
                } else {
                    CraftSpiritGateBlockedView(onBack: { router.craftPath.removeAll() })
                }
            }
        }
        .task(id: hasSpirit) {
            guard hasSpirit else {
                router.craftPath.removeAll()
                return
            }
            await viewModel.loadInitial()
        }
        .onChange(of: appState.isOffline) { _, offline in
            viewModel.applyEnvironment(isOffline: offline)
            teachViewModel.applyEnvironment(isOffline: offline)
        }
        .onChange(of: hasSpirit) { _, spiritReady in
            guard spiritReady else {
                router.craftPath.removeAll()
                return
            }
            Task { await viewModel.loadInitial() }
        }
    }

    @ViewBuilder
    private func craftDestination(_ route: CraftRoute) -> some View {
        switch route {
        case .redeem:
            CraftRedeemHostView(
                appState: appState,
                fallbackTreasury: viewModel.board.treasury,
                onBack: { router.popCraft() }
            )
        case .teachSkill:
            TeachSkillView(
                viewModel: teachViewModel,
                onBack: { router.popCraft() },
                onSelfTest: { router.pushCraft(.selfTest($0)) },
                onCreated: { content in
                    viewModel.cacheDetail(content)
                    teachViewModel.draft = TeachSkillDraft.empty
                    router.craftPath.removeAll()
                    Task { await viewModel.refresh() }
                }
            )
        case let .skillDetail(id):
            CraftSkillDetailHostView(
                appState: appState,
                listViewModel: viewModel,
                craftID: id,
                prefetched: skillDetailPrefetch(craftID: id),
                onBack: { router.popCraft() },
                onSelfTest: { router.pushCraft(.selfTest($0)) },
                onDeleted: {
                    viewModel.removeCachedDetail(id: id)
                    router.popCraft()
                    Task { await viewModel.refresh() }
                }
            )
        case let .selfTest(context):
            CraftSelfTestHostView(
                appState: appState,
                context: context,
                onBack: { router.popCraft() },
                onFinish: { router.popCraft() },
                onTuneDescription: { router.popCraft() }
            )
        }
    }

    private func skillDetailPrefetch(craftID: String) -> CraftSkillDetailContent? {
        if let cached = viewModel.cachedDetail(id: craftID) {
            return cached
        }
        guard !appState.usesRemoteAPI else { return nil }
        return CraftBoard.sample.skillDetail(id: craftID)
    }
}

private struct CraftSpiritGateBlockedView: View {
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: KelinSpacing.section) {
            Text(String(localized: "还传不了艺"))
                .font(.system(size: 17, weight: .semibold))
            Button(String(localized: "返回"), action: onBack)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KelinColor.backgroundBase)
    }
}
