import SwiftUI

struct RoomView: View {
    @Bindable var viewModel: RoomViewModel
    @Bindable var router: AppRouter

    @State private var showMoreMenu = false
    @State private var showPaperNote = false
    @State private var showsRecallGuide = false
    @State private var crossfadeProgress = 1.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            RoomTopBar(
                subtitle: viewModel.topBarSubtitle,
                snapshotVersion: viewModel.snapshotVersion,
                isAway: viewModel.scene.primaryState == .away,
                onMoreTap: { applyHotspot(.more) }
            )
            .padding(.horizontal, KelinSpacing.pageHorizontal)

            ZStack(alignment: .top) {
                if let outgoingScene = viewModel.outgoingScene {
                    roomSceneStack(for: outgoingScene)
                        .opacity(1 - crossfadeProgress)
                        .allowsHitTesting(false)
                }

                roomSceneStack(for: viewModel.scene)
                    .opacity(viewModel.outgoingScene == nil ? 1 : crossfadeProgress)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onChange(of: outgoingSceneIdentity) { _, identity in
                guard identity != nil else {
                    crossfadeProgress = 1
                    return
                }
                crossfadeProgress = 0
                if reduceMotion {
                    crossfadeProgress = 1
                } else {
                    withAnimation(.easeInOut(duration: RoomRefreshRules.crossFadeDuration)) {
                        crossfadeProgress = 1
                    }
                }
            }

            VStack(spacing: KelinSpacing.small) {
                if let banner = viewModel.scene.offlineBannerText {
                    Text(banner)
                        .kelinTypography(KelinTypography.label, color: KelinColor.accentWarm)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, KelinSpacing.xSmall)
                        .background(KelinColor.surfaceSecondary.opacity(0.85))
                        .clipShape(Capsule())
                }

                if let recallMessage = viewModel.recallMessage {
                    Text(recallMessage)
                        .kelinTypography(KelinTypography.label, color: KelinColor.accentWarm)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }

                if let presenceLine = PresenceShortCopy.line(for: viewModel.scene.primaryState),
                   viewModel.scene.primaryState != .away {
                    Text(presenceLine)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(KelinColor.textPrimary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, KelinSpacing.pageHorizontal)
            .padding(.vertical, viewModel.scene.primaryState == .away ? 0 : KelinSpacing.small)

            RoomDockView(
                primaryAction: viewModel.scene.primaryDockAction,
                onPrimary: { handlePrimaryDockAction(viewModel.scene.primaryDockAction) },
                onCraft: { router.select(.craft) },
                onAsk: { router.select(.ask) },
                onMessages: { router.select(.messages) }
            )
            .padding(.horizontal, KelinSpacing.pageHorizontal)
            .padding(.bottom, KelinSpacing.standard)
        }
        .kelinScreenBackground()
        .kelinConstrainedContentWidth()
        .navigationBarHidden(true)
        .overlay {
            if showMoreMenu {
                RoomMoreMenuSheet(
                    model: viewModel.moreMenu,
                    router: router,
                    onDismiss: { showMoreMenu = false }
                )
                .transition(.identity)
            }
        }
        .sheet(isPresented: $showPaperNote) {
            let letter = viewModel.scene.letter ?? RoomLetter(
                titleKey: "away_visit",
                displayTitle: "去看看守灯的那只，天亮前回来。"
            )
            RoomPaperNoteSheet(letter: letter) {
                showPaperNote = false
            }
        }
        .alert(LostRecallGuide.title, isPresented: $showsRecallGuide) {
            Button(LostRecallGuide.foodButton) {
                viewModel.submitFoodRecall()
            }
            Button(String(localized: "先不用"), role: .cancel) {}
        } message: {
            Text(LostRecallGuide.message)
        }
    }

    private var outgoingSceneIdentity: RoomSceneVisualIdentity? {
        viewModel.outgoingScene.map(RoomRefreshRules.visualIdentity(for:))
    }

    private func roomSceneStack(for scene: RoomSceneModel) -> some View {
        RoomSceneStack(
            scene: scene,
            spiritName: viewModel.spiritName,
            dialogueLine: viewModel.dialogueLine,
            onSpiritTap: { applyHotspot(.spirit) },
            onBookshelfTap: { applyHotspot(.bookshelf) },
            onPaperNoteTap: {
                showPaperNote = true
            },
            onTripTap: { router.push(.social) },
            showsRecallButton: viewModel.showsAwayRecall,
            isRecalling: viewModel.isRecalling,
            onRecall: { viewModel.submitFoodRecall() }
        )
        .padding(.horizontal, KelinSpacing.pageHorizontal)
    }

    private func applyHotspot(_ hotspot: RoomHotspot) {
        apply(viewModel.action(for: hotspot))
    }

    private func apply(_ action: RoomHotspotAction) {
        switch action {
        case .showSpiritDialogue:
            Task {
                try? await Task.sleep(for: .seconds(RoomHotspotRules.spiritDialogueTimeout))
                viewModel.expireSpiritDialogueIfNeeded()
            }
        case .openChat:
            router.push(.chat)
        case .openRecallGuide:
            showsRecallGuide = true
        case .showPaperNote:
            showPaperNote = true
        case .openSocial:
            router.push(.social)
        case .openMemory:
            router.push(.memory)
        case .showMoreMenu:
            showMoreMenu = true
        case .none:
            break
        }
    }

    private func handlePrimaryDockAction(_ action: RoomDockAction) {
        switch action {
        case .chat:
            router.push(.chat)
        case .recall:
            showsRecallGuide = true
        case .social:
            router.push(.social)
        case .history:
            router.push(.memory)
        }
    }
}

private struct RoomTopBar: View {
    let subtitle: String
    let snapshotVersion: Int
    var isAway: Bool = false
    let onMoreTap: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                if !subtitle.isEmpty {
                    HStack(spacing: 6) {
                        if isAway {
                            Circle()
                                .fill(KelinColor.accentCold)
                                .frame(width: 6, height: 6)
                                .shadow(color: KelinColor.accentCold, radius: 4)
                        }

                        Text(subtitle)
                            .font(.system(size: 13))
                            .foregroundStyle(KelinColor.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                }
                #if DEBUG
                Text("snapshot \(snapshotVersion)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(KelinColor.textSecondary.opacity(0.8))
                    .accessibilityIdentifier("room.snapshotVersion")
                #endif
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onMoreTap) {
                Image(systemName: "ellipsis")
                    .font(.system(size: KelinIconSize.standard, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
                    .frame(
                        width: RoomHotspotRules.minimumTouchTarget,
                        height: RoomHotspotRules.minimumTouchTarget
                    )
                    .background(KelinColor.surfaceSecondary.opacity(0.7))
                    .clipShape(Circle())
                    .overlay {
                        Circle().stroke(Color.white.opacity(0.06), lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(RoomHotspotRules.accessibilityLabel(for: .more))
            .accessibilityHint(RoomHotspotRules.accessibilityHint(for: .more))
        }
    }
}

#if DEBUG
enum RoomPreviewFactory {
    @MainActor
    static func viewModel(
        status: SpiritStatus = .home,
        isOffline: Bool = false
    ) -> RoomViewModel {
        RoomViewModel(
            spirit: previewSpirit(status: status),
            room: previewRoom(status: status),
            isOffline: isOffline
        )
    }

    private static func previewSpirit(status: SpiritStatus) -> Spirit {
        Spirit(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000101")!,
            userID: UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!,
            name: "雾生",
            egg: .warm,
            inviteCode: "ABCD2345",
            stage: .whelp,
            status: status,
            preferences: SpiritPreferences(
                ttsOn: false,
                pushOn: false,
                visitOn: true,
                dndStart: "23:00",
                dndEnd: "08:00",
                timezone: "Asia/Shanghai",
                defaultCity: nil,
                locationWeatherOn: false,
                remoteSearchOn: true
            ),
            awayUntil: nil,
            studyUntil: nil,
            lastInteractAt: Date(timeIntervalSince1970: 1_700_000_000),
            createdAt: Date(timeIntervalSince1970: 1_700_000_000),
            updatedAt: Date(timeIntervalSince1970: 1_700_000_000),
            version: 1
        )
    }

    private static func previewRoom(status: SpiritStatus) -> RoomSnapshot {
        RoomSnapshot(
            stageImageKey: "whelp_image",
            letterKey: status == .lost ? "room.letter.lost" : nil,
            textStatus: "在家",
            status: status
        )
    }
}

#Preview("房间 home") {
    RoomView(
        viewModel: RoomPreviewFactory.viewModel(status: .home),
        router: AppRouter()
    )
}

#Preview("房间 lost") {
    RoomView(
        viewModel: RoomPreviewFactory.viewModel(status: .lost),
        router: AppRouter()
    )
}
#endif
