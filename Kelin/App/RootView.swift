import SwiftUI

struct RootView: View {
    @Bindable var router: AppRouter
    @Bindable var appState: AppState
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            switch appState.phase {
            case .ready:
                readyContent
            case .needsAgreement:
                AgreementView(appState: appState)
            case .needsEggSelection:
                EggSelectionView(appState: appState)
            case .needsFirstConversation:
                readyContent
            case .recoverableError:
                LaunchGateView(phase: appState.phase) {
                    appState.retryFromError()
                }
            default:
                LaunchGateView(phase: appState.phase) {
                    appState.retryFromError()
                }
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            if case .recoverableError(.networkUnavailable) = appState.phase {
                appState.retryFromError()
            }
        }
    }

    private var readyContent: some View {
        ZStack {
            speakStack
                .opacity(router.roomTab == .speak ? 1 : 0)
                .allowsHitTesting(router.roomTab == .speak)
                .accessibilityHidden(router.roomTab != .speak)
                .zIndex(router.roomTab == .speak ? 1 : 0)
            CraftHostView(appState: appState, router: router, hasSpirit: appState.hasSpiritForV3)
                .opacity(router.roomTab == .craft ? 1 : 0)
                .allowsHitTesting(router.roomTab == .craft)
                .accessibilityHidden(router.roomTab != .craft)
                .zIndex(router.roomTab == .craft ? 1 : 0)
            AskHostView(appState: appState, router: router, hasSpirit: appState.hasSpiritForV3)
                .opacity(router.roomTab == .ask ? 1 : 0)
                .allowsHitTesting(router.roomTab == .ask)
                .accessibilityHidden(router.roomTab != .ask)
                .zIndex(router.roomTab == .ask ? 1 : 0)
            WizardHostView(
                appState: appState,
                router: router,
                hasSpirit: appState.hasSpiritForV3
            )
                .opacity(router.roomTab == .wizard ? 1 : 0)
                .allowsHitTesting(router.roomTab == .wizard)
                .accessibilityHidden(router.roomTab != .wizard)
                .zIndex(router.roomTab == .wizard ? 1 : 0)
        }
        .background(KelinColor.backgroundBase)
        .onChange(of: appState.hasSpiritForV3) { _, hasSpirit in
            appState.syncSpiritChatConnection()
            guard !hasSpirit else { return }
            router.craftPath.removeAll()
            router.askPath.removeAll()
            router.wizardPath.removeAll()
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            appState.resumeSpiritChatIfNeeded()
            Task {
                await appState.refreshRoomIfReady()
            }
        }
    }

    private var speakStack: some View {
        NavigationStack(path: $router.path) {
            Group {
                if let snapshot = appState.sessionStore.snapshot,
                   let spirit = snapshot.spirit {
                    RoomHostView(
                        appState: appState,
                        router: router,
                        spirit: spirit,
                        room: snapshot.room
                    )
                    .id(spirit.id)
                } else {
                    readyFallback
                }
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .chat:
                    ChatHostView(appState: appState, router: router)
                case .memory:
                    MemoryHostView(appState: appState, router: router)
                case .messages:
                    SpiritChatListHostView(
                        hasSpirit: appState.hasSpiritForV3,
                        chatService: appState.spiritChatService,
                        gapFillGeneration: appState.chatGapFillGeneration,
                        ackToken: appState.spiritChatAckToken,
                        acks: appState.spiritChatAcks,
                        listToken: appState.spiritChatListToken,
                        listItems: appState.spiritChatListItems,
                        readToken: appState.spiritChatReadToken,
                        readUpdates: appState.spiritChatReadUpdates,
                        visibilityToken: appState.spiritChatVisibilityToken,
                        visibilityEvents: appState.spiritChatVisibility,
                        profileToken: appState.spiritChatProfileToken,
                        profiles: appState.spiritChatProfiles,
                        incomingToken: appState.spiritChatIncomingToken,
                        incomingMessages: appState.spiritChatIncoming,
                        onSend: { appState.enqueueSpiritChat($0) },
                        onMarkRead: { appState.markSpiritChatRead(threadID: $0) },
                        onEndRead: { appState.endSpiritChatRead() },
                        onClear: { appState.clearSpiritChat(threadID: $0) },
                        onBack: { router.pop() }
                    )
                case .social:
                    SocialHostView(appState: appState, router: router)
                case .settings:
                    SettingsHostView(appState: appState, router: router)
                case .feedback:
                    FeedbackHostView(appState: appState, onBack: { router.pop() })
                case .ownSpirit:
                    if let spirit = appState.sessionStore.snapshot?.spirit {
                        OwnSpiritHostView(appState: appState, spirit: spirit) {
                            router.pop()
                        }
                    } else {
                        RoutePlaceholderView(route: route)
                    }
                default:
                    RoutePlaceholderView(route: route)
                }
            }
            .sheet(item: $router.sheet) { sheet in
                SheetPlaceholderView(router: router, sheet: sheet)
            }
        }
    }

    private var readyFallback: some View {
        VStack(spacing: KelinSpacing.section) {
            Text(String(localized: "房间还没准备好"))
                .kelinTypography(KelinTypography.pageTitle)

            Text(String(localized: "相处，会在身上留下痕迹。"))
                .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                .multilineTextAlignment(.center)

            Button {
                Task {
                    await appState.discardLocalCacheAndReload()
                }
            } label: {
                Text(String(localized: "重新同步"))
            }
            .buttonStyle(.kelinPrimary)
        }
        .padding(KelinSpacing.pageHorizontal)
        .kelinScreenBackground()
    }
}

private struct RoutePlaceholderView: View {
    let route: Route

    var body: some View {
        Text(String(localized: "路由占位"))
            .kelinTypography(KelinTypography.pageTitle)
            .kelinScreenBackground()
            .navigationTitle(route.placeholderTitle)
            .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SheetPlaceholderView: View {
    @Bindable var router: AppRouter
    let sheet: SheetRoute

    var body: some View {
        VStack(spacing: KelinSpacing.section) {
            Text(String(localized: "弹层占位"))
                .kelinTypography(KelinTypography.pageTitle)

            Button {
                router.dismissSheet()
            } label: {
                Text(String(localized: "关闭"))
            }
            .buttonStyle(.kelinPrimary)
        }
        .padding(KelinSpacing.pageHorizontal)
        .kelinScreenBackground()
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

private extension Route {
    var placeholderTitle: String {
        switch self {
        case .chat:
            String(localized: "对话")
        case .memory:
            String(localized: "记忆")
        case .messages:
            String(localized: "消息")
        case .social:
            String(localized: "社交")
        case .settings:
            String(localized: "设置")
        case .feedback:
            String(localized: "意见箱")
        case .ownSpirit:
            String(localized: "精灵")
        #if DEBUG
        case .debug:
            String(localized: "调试")
        #endif
        }
    }
}

private extension SheetRoute {
    var placeholderTitle: String {
        switch self {
        case .letter:
            String(localized: "来信")
        case .memoryDetail:
            String(localized: "记忆详情")
        case .editMemory:
            String(localized: "编辑记忆")
        case .renameSpirit:
            String(localized: "改名")
        case .addFriend:
            String(localized: "添加好友")
        case .friendDetail:
            String(localized: "好友详情")
        case .permission:
            String(localized: "权限说明")
        }
    }
}

#Preview("根视图") {
    let environment = AppEnvironment.preview
    RootView(router: AppRouter(), appState: environment.makeAppState())
}
