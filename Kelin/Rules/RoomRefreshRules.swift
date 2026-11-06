import Foundation

struct RoomSceneVisualIdentity: Equatable, Sendable {
    let primaryState: SpiritStatus
    let title: String
    let statusText: String
    let letter: RoomLetter?
    let spiritVisible: Bool
    let stageImageName: String
}

enum RoomRefreshRules {
    static let crossFadeDuration: TimeInterval = 0.35
    /// 回前台每次都重新拉 bootstrap，不再按间隔跳过。
    static let foregroundRefreshInterval: TimeInterval = 0

    static func visualIdentity(for scene: RoomSceneModel) -> RoomSceneVisualIdentity {
        RoomSceneVisualIdentity(
            primaryState: scene.primaryState,
            title: scene.title,
            statusText: scene.statusText,
            letter: scene.letter,
            spiritVisible: scene.spiritVisible,
            stageImageName: scene.stageImageName
        )
    }

    static func shouldCrossFade(from oldScene: RoomSceneModel, to newScene: RoomSceneModel) -> Bool {
        visualIdentity(for: oldScene) != visualIdentity(for: newScene)
    }

    static func shouldRefresh(lastRefreshAt: Date?, now: Date) -> Bool {
        _ = (lastRefreshAt, now)
        return true
    }
}
