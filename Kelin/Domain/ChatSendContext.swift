import Foundation

struct ChatSendContext: Equatable, Sendable, Codable {
    let timezone: String
    let localHour: Int
    let weather: String
    let city: String?

    static func make(
        weather: String?,
        city: String? = nil,
        now: Date = Date(),
        timeZone: TimeZone = .current
    ) -> ChatSendContext {
        let calendar = Calendar.current
        let hour = calendar.dateComponents(in: timeZone, from: now).hour ?? 0
        return ChatSendContext(
            timezone: timeZone.identifier,
            localHour: hour,
            weather: weather ?? "unknown",
            city: city
        )
    }
}

struct ChatSendPayload: Equatable, Sendable, Codable {
    let messageID: UUID
    let clientMessageID: UUID
    let content: String
    let context: ChatSendContext
}

struct ChatInlineSpeechAudio: Equatable, Sendable {
    let audioURL: URL
    let playbackURL: URL
    let mime: String
    let durationMs: Int
    let expiresAt: Date
    let cacheHit: Bool
}

struct ChatTurnResult: Equatable, Sendable {
    let userMessage: ChatMessage
    let spiritMessage: ChatMessage
    let conversationWindowID: UUID
    let shouldExtract: Bool
    let usesStubProvider: Bool
    let patch: SessionPatch
    let speechAudio: ChatInlineSpeechAudio?

    init(
        userMessage: ChatMessage,
        spiritMessage: ChatMessage,
        conversationWindowID: UUID,
        shouldExtract: Bool,
        usesStubProvider: Bool,
        patch: SessionPatch,
        speechAudio: ChatInlineSpeechAudio? = nil
    ) {
        self.userMessage = userMessage
        self.spiritMessage = spiritMessage
        self.conversationWindowID = conversationWindowID
        self.shouldExtract = shouldExtract
        self.usesStubProvider = usesStubProvider
        self.patch = patch
        self.speechAudio = speechAudio
    }
}

enum ChatGenerationState: Equatable, Sendable {
    case idle
    case generating(clientMessageID: UUID)
}
