import SwiftUI

struct AskSpiritDetailHostView: View {
    @Bindable var appState: AppState
    let spiritID: String
    let isOfficial: Bool
    let onBack: () -> Void
    var onChat: (String) -> Void = { _ in }

    @State private var viewModel: AskSpiritDetailViewModel

    init(
        appState: AppState,
        spiritID: String,
        isOfficial: Bool,
        onBack: @escaping () -> Void,
        onChat: @escaping (String) -> Void = { _ in }
    ) {
        self.appState = appState
        self.spiritID = spiritID
        self.isOfficial = isOfficial
        self.onBack = onBack
        self.onChat = onChat
        _viewModel = State(initialValue: appState.makeAskSpiritDetailViewModel(spiritID: spiritID))
    }

    var body: some View {
        Group {
            if let profile = viewModel.profile {
                AskSpiritDetailView(
                    profile: profile,
                    showsChatButton: AskPresentationRules.showsSpiritChatButton(
                        hasSpirit: appState.hasSpiritForV3,
                        viewerSpiritID: appState.sessionStore.snapshot?.spirit?.id,
                        profileSpiritID: spiritID,
                        isOfficial: isOfficial
                    ),
                    onBack: onBack,
                    onChat: { onChat(profile.name) }
                )
            } else if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(KelinColor.backgroundBase)
            } else {
                AskSpiritMissingView(onBack: onBack)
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

struct AskSpiritMissingView: View {
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: KelinSpacing.section) {
            Text(String(localized: "找不到这位精灵"))
                .font(.system(size: 17, weight: .semibold))
            Button(String(localized: "返回"), action: onBack)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KelinColor.backgroundBase)
    }
}
