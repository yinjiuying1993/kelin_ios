import SwiftUI

struct AskSpiritDetailHostView: View {
    @Bindable var appState: AppState
    let spiritID: String
    let onBack: () -> Void

    @State private var viewModel: AskSpiritDetailViewModel

    init(appState: AppState, spiritID: String, onBack: @escaping () -> Void) {
        self.appState = appState
        self.spiritID = spiritID
        self.onBack = onBack
        _viewModel = State(initialValue: appState.makeAskSpiritDetailViewModel(spiritID: spiritID))
    }

    var body: some View {
        Group {
            if let profile = viewModel.profile {
                AskSpiritDetailView(profile: profile, onBack: onBack)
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
