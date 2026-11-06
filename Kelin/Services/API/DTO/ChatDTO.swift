import Foundation

struct ChatContextDTO: Codable, Sendable, Equatable {
    let timezone: String
    let localHour: Int
    let weather: String
    let city: String?

    enum CodingKeys: String, CodingKey {
        case timezone
        case localHour = "local_hour"
        case weather
        case city
    }
}

struct ChatRequestDTO: Encodable, Sendable, Equatable {
    let clientMessageID: UUID
    let content: String
    let source: String
    let context: ChatContextDTO

    enum CodingKeys: String, CodingKey {
        case clientMessageID = "client_message_id"
        case content
        case source
        case context
    }
}

struct ChatMessageDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let content: String
    let clientID: UUID?
    let sourceRefs: [MessageSourceRefDTO]

    enum CodingKeys: String, CodingKey {
        case id
        case content
        case clientID = "client_id"
        case sourceRefs = "source_refs"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        content = try container.decode(String.self, forKey: .content)
        clientID = try container.decodeIfPresent(UUID.self, forKey: .clientID)
        sourceRefs = try container.decodeIfPresent([MessageSourceRefDTO].self, forKey: .sourceRefs) ?? []
    }
}

struct ChatUsageDTO: Decodable, Sendable, Equatable {
    let inputUnits: Int
    let outputUnits: Int

    enum CodingKeys: String, CodingKey {
        case inputUnits = "input_units"
        case outputUnits = "output_units"
    }
}

struct ChatTurnResourceDTO: Decodable, Sendable, Equatable {
    let type: String
    let userMessage: ChatMessageDTO
    let spiritMessage: ChatMessageDTO
    let conversationWindowID: UUID
    let shouldExtract: Bool
    let usage: ChatUsageDTO
    let generationSource: String?
    let speechAudio: SpeechAudioResourceDTO?

    enum CodingKeys: String, CodingKey {
        case type
        case userMessage = "user_message"
        case spiritMessage = "spirit_message"
        case conversationWindowID = "conversation_window_id"
        case shouldExtract = "should_extract"
        case usage
        case generationSource = "generation_source"
        case speechAudio = "speech_audio"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decode(String.self, forKey: .type)
        userMessage = try container.decode(ChatMessageDTO.self, forKey: .userMessage)
        spiritMessage = try container.decode(ChatMessageDTO.self, forKey: .spiritMessage)
        conversationWindowID = try container.decode(UUID.self, forKey: .conversationWindowID)
        shouldExtract = try container.decode(Bool.self, forKey: .shouldExtract)
        usage = try container.decode(ChatUsageDTO.self, forKey: .usage)
        generationSource = try container.decodeIfPresent(String.self, forKey: .generationSource)
        if container.contains(.speechAudio) {
            speechAudio = try container.decode(SpeechAudioResourceDTO?.self, forKey: .speechAudio)
        } else {
            speechAudio = nil
            KelinLog.api.info("chat_speech_audio_absent")
        }
    }
}

struct ChatMutationResultDTO: Decodable, Sendable, Equatable {
    let resource: ChatTurnResourceDTO
    let patch: SessionPatchDTO
    let quotas: [QuotaEntryDTO]?
    let events: [MutationEventDTO]

    enum CodingKeys: String, CodingKey {
        case resource
        case patch
        case quotas
        case events
        case notificationActions = "notification_actions"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try MutationEnvelopeCoding.rejectNotificationActions(
            in: container,
            key: .notificationActions
        )
        resource = try container.decode(ChatTurnResourceDTO.self, forKey: .resource)
        patch = try container.decode(SessionPatchDTO.self, forKey: .patch)
        quotas = try container.decodeIfPresent([QuotaEntryDTO].self, forKey: .quotas)
        events = try container.decodeIfPresent([MutationEventDTO].self, forKey: .events) ?? []
    }
}
