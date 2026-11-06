import SwiftUI

/// 传艺空态 / orb 内使用的圆形精灵头像（与 Stitch 稿一致，非 SF Symbol）。
struct CraftSpiritPortraitView: View {
    let stageImageName: String
    var diameter: CGFloat = 80

    var body: some View {
        ZStack {
            Circle()
                .fill(KelinColor.accent.opacity(0.25))
                .frame(width: diameter * 1.15, height: diameter * 1.15)
                .blur(radius: diameter * 0.15)

            portraitImage
                .frame(width: diameter, height: diameter)
                .clipShape(Circle())
                .overlay {
                    Circle()
                        .stroke(Color(red: 199 / 255, green: 191 / 255, blue: 255 / 255).opacity(0.3), lineWidth: 1)
                }
                .shadow(color: KelinColor.accent.opacity(0.85), radius: diameter * 0.1)
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var portraitImage: some View {
        switch stageImageName {
        case "formed_image":
            Image("SpiritFormed")
                .resizable()
                .scaledToFill()
        case "awake_image":
            Image("SpiritAwake")
                .resizable()
                .scaledToFill()
                .blendMode(.screen)
        default:
            Image("SpiritWhelp")
                .resizable()
                .scaledToFill()
                .blendMode(.screen)
        }
    }
}
