import Foundation

enum EggType: String, Codable, Sendable, CaseIterable {
    case warm
    case cold
    case wild
}

enum SpiritStage: String, Codable, Sendable {
    case whelp
    case formed
    case awake
}

enum SpiritStatus: String, Codable, Sendable {
    case home
    case away
    case study
    case lost
}

struct SpiritPreferences: Equatable, Sendable, Codable {
    let ttsOn: Bool
    let pushOn: Bool
    let visitOn: Bool
    let dndStart: String
    let dndEnd: String
    let timezone: String
    let defaultCity: String?
    let locationWeatherOn: Bool
    let remoteSearchOn: Bool
}

struct Spirit: Equatable, Sendable, Identifiable, Codable {
    let id: UUID
    let userID: UUID
    var name: String
    let egg: EggType
    let inviteCode: String
    var stage: SpiritStage
    var status: SpiritStatus
    var preferences: SpiritPreferences
    var awayUntil: Date?
    var studyUntil: Date?
    var lastInteractAt: Date
    var createdAt: Date
    var updatedAt: Date
    var version: Int
}

struct OnboardingState: Equatable, Sendable, Codable {
    let required: Bool
    let step: Int
    let totalSteps: Int
    let completedAt: Date?
}

struct CreateSpiritConsents: Equatable, Sendable {
    struct Disclosure: Equatable, Sendable {
        let documentVersion: String
        let explicitlyAccepted: Bool
    }

    struct DisplayedDocument: Equatable, Sendable {
        let documentVersion: String
        let displayed: Bool
    }

    let aiDisclosure: Disclosure
    let dataNotice: DisplayedDocument
    let userTerms: DisplayedDocument
}

struct CreateSpiritResult: Equatable, Sendable {
    let spirit: Spirit
    let onboarding: OnboardingState
    let snapshotVersion: Int
    let room: RoomSnapshot?

    init(
        spirit: Spirit,
        onboarding: OnboardingState,
        snapshotVersion: Int,
        room: RoomSnapshot? = nil
    ) {
        self.spirit = spirit
        self.onboarding = onboarding
        self.snapshotVersion = snapshotVersion
        self.room = room
    }
}
