import Foundation

enum RoomDockAction: String, Equatable, Sendable, Codable {
    case chat
    case social
    case recall
    case history
}

struct RoomLetter: Equatable, Sendable, Codable {
    let titleKey: String
    let displayTitle: String
}

struct RoomSceneModel: Equatable, Sendable {
    let primaryState: SpiritStatus
    let isOffline: Bool
    let title: String
    let statusText: String
    let offlineBannerText: String?
    let letter: RoomLetter?
    let spiritVisible: Bool
    let primaryDockAction: RoomDockAction
    let stageImageName: String
}

struct RoomRulesInput: Equatable, Sendable {
    let spirit: Spirit
    let room: RoomSnapshot?
    let isOffline: Bool
}
