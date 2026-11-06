import Foundation

enum PendingOperationKind: String, Codable, CaseIterable, Sendable {
    case chat
    case memorySeal
    case memoryDelete
}

enum PendingOperationState: String, Codable, CaseIterable, Sendable {
    case pending
    case inFlight
    case failed
    case succeeded
}

enum DraftKind: String, Codable, CaseIterable, Sendable {
    case chat
    case onboardingConversation
    case onboardingStableIDs
    case extractStableIDs
    case memoryStableIDs
    case p16p20StableIDs
    case v3StableIDs
}

enum CachedMessageSendState: String, Codable, CaseIterable, Sendable {
    case queued
    case sent
    case failed
}
