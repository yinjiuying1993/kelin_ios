import SwiftUI

struct RoomHostView: View {
    @Bindable var appState: AppState
    @Bindable var router: AppRouter

    let spirit: Spirit
    let room: RoomSnapshot?

    @State private var viewModel: RoomViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        appState: AppState,
        router: AppRouter,
        spirit: Spirit,
        room: RoomSnapshot?
    ) {
        self.appState = appState
        self.router = router
        self.spirit = spirit
        self.room = room
        _viewModel = State(
            initialValue: appState.makeRoomViewModel(spirit: spirit, room: room)
        )
    }

    var body: some View {
        RoomView(viewModel: viewModel, router: router)
            .onChange(of: refreshToken) { _, _ in
                viewModel.applySnapshotUpdate(
                    spirit: spirit,
                    room: room,
                    isOffline: appState.isOffline,
                    animated: !reduceMotion,
                    latestMemories: appState.sessionStore.snapshot?.latestMemories ?? []
                )
            }
            .onChange(of: router.path) { _, _ in
                Task { await viewModel.reloadOwnSpiritChrome() }
            }
            .task {
                await viewModel.reloadOwnSpiritChrome()
            }
    }

    private var refreshToken: RoomRefreshToken {
        RoomRefreshToken(
            snapshotVersion: appState.sessionStore.snapshot?.snapshotVersion ?? 0,
            spiritVersion: spirit.version,
            spiritStatus: spirit.status,
            roomStageImageKey: room?.stageImageKey,
            roomLetterKey: room?.letterKey,
            roomTextStatus: room?.textStatus,
            roomStatus: room?.status,
            isOffline: appState.isOffline,
            latestMemoryIDs: appState.sessionStore.snapshot?.latestMemories.map(\.id) ?? []
        )
    }
}

private struct RoomRefreshToken: Equatable {
    let snapshotVersion: Int
    let spiritVersion: Int
    let spiritStatus: SpiritStatus
    let roomStageImageKey: String?
    let roomLetterKey: String?
    let roomTextStatus: String?
    let roomStatus: SpiritStatus?
    let isOffline: Bool
    let latestMemoryIDs: [UUID]
}
