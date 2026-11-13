import SwiftUI

struct RoomSceneStack: View {
    let scene: RoomSceneModel
    let spiritName: String
    var dialogueLine: String?
    var onSpiritTap: () -> Void = {}
    var onBookshelfTap: (() -> Void)?
    var onPaperNoteTap: (() -> Void)?
    var onTripTap: (() -> Void)?
    var showsRecallButton = true
    var isRecalling = false
    var onRecall: () -> Void = {}

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if scene.primaryState == .home {
                    RoomHomeEnvironmentView(
                        scene: scene,
                        canvasSize: geometry.size,
                        onBookshelfTap: onBookshelfTap,
                        onPaperNoteTap: onPaperNoteTap
                    )
                } else if scene.primaryState == .away {
                    RoomAwayEnvironmentView(
                        scene: scene,
                        spiritName: spiritName,
                        canvasSize: geometry.size,
                        onPaperNoteTap: onPaperNoteTap,
                        onTripTap: onTripTap,
                        showsRecallButton: showsRecallButton,
                        isRecalling: isRecalling,
                        onRecall: onRecall
                    )
                } else {
                    legacyEnvironment(state: scene.primaryState, canvasSize: geometry.size)
                }

                if scene.spiritVisible {
                    RoomSpiritEntityView(
                        stageImageName: scene.stageImageName,
                        spiritName: spiritName,
                        canvasSize: geometry.size,
                        onTap: onSpiritTap,
                        dialogueLine: dialogueLine
                    )
                }

                if scene.primaryState != .home && scene.primaryState != .away, let letter = scene.letter {
                    RoomLetterCard(letter: letter, canvasSize: geometry.size)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }

    @ViewBuilder
    private func legacyEnvironment(state: SpiritStatus, canvasSize: CGSize) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: KelinRadius.large)
                .fill(KelinColor.surfaceSecondary.opacity(0.55))
                .frame(width: canvasSize.width * 0.92, height: canvasSize.height * 0.18)
                .position(x: canvasSize.width * 0.5, y: canvasSize.height * 0.82)

            if state == .study {
                RoundedRectangle(cornerRadius: KelinRadius.small)
                    .fill(KelinColor.accentSurface)
                    .frame(width: canvasSize.width * 0.22, height: canvasSize.height * 0.08)
                    .overlay {
                        Image(systemName: "book.pages")
                            .foregroundStyle(KelinColor.accent)
                    }
                    .position(x: canvasSize.width * 0.22, y: canvasSize.height * 0.58)
            }
        }
        .allowsHitTesting(false)
    }
}

private struct RoomLetterCard: View {
    let letter: RoomLetter
    let canvasSize: CGSize

    var body: some View {
        Text(letter.displayTitle)
            .kelinTypography(KelinTypography.secondary, color: KelinColor.textPrimary)
            .multilineTextAlignment(.leading)
            .lineLimit(2)
            .minimumScaleFactor(0.85)
            .padding(.horizontal, KelinSpacing.compact)
            .padding(.vertical, KelinSpacing.small)
            .frame(maxWidth: canvasSize.width * 0.42, alignment: .leading)
            .background(KelinColor.surfacePrimary.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small))
            .overlay {
                RoundedRectangle(cornerRadius: KelinRadius.small)
                    .stroke(KelinColor.borderSubtle, lineWidth: 1)
            }
            .position(x: canvasSize.width * 0.34, y: canvasSize.height * 0.74)
            .accessibilityLabel(letter.displayTitle)
            .allowsHitTesting(false)
    }
}
