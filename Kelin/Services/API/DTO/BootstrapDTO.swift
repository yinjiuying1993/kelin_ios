import Foundation

struct BootstrapDataDTO: Decodable, Sendable, Equatable {
    let schemaVersion: Int
    let snapshotVersion: Int
    let apiVersion: String
    let spirit: SpiritDTO?
    let room: RoomSnapshotDTO?
    let onboarding: OnboardingDTO?
    let latestMemories: [MemorySummaryDTO]
    let unreadPostcards: [PostcardSummaryDTO]
    let quotas: [QuotaEntryDTO]
    let featureFlags: FeatureFlagsDTO

    enum CodingKeys: String, CodingKey {
        case schemaVersion = "schema_version"
        case snapshotVersion = "snapshot_version"
        case apiVersion = "api_version"
        case spirit
        case room
        case onboarding
        case latestMemories = "latest_memories"
        case unreadPostcards = "unread_postcards"
        case quotas
        case featureFlags = "feature_flags"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 2
        snapshotVersion = try container.decode(Int.self, forKey: .snapshotVersion)
        apiVersion = try container.decodeIfPresent(String.self, forKey: .apiVersion) ?? "v1"
        spirit = try container.decodeIfPresent(SpiritDTO.self, forKey: .spirit)
        room = try container.decodeIfPresent(RoomSnapshotDTO.self, forKey: .room)
        onboarding = try container.decodeIfPresent(OnboardingDTO.self, forKey: .onboarding)
        latestMemories = try container.decodeIfPresent([MemorySummaryDTO].self, forKey: .latestMemories) ?? []
        unreadPostcards = try container.decodeIfPresent([PostcardSummaryDTO].self, forKey: .unreadPostcards) ?? []
        quotas = try container.decodeIfPresent([QuotaEntryDTO].self, forKey: .quotas) ?? []
        featureFlags = try container.decode(FeatureFlagsDTO.self, forKey: .featureFlags)
    }
}

struct RoomSnapshotDTO: Decodable, Sendable, Equatable {
    let stageImageKey: String
    let letterKey: String?
    let textStatus: String
    let status: String

    enum CodingKeys: String, CodingKey {
        case stageImageKey = "stage_image_key"
        case letterKey = "letter_key"
        case textStatus = "text_status"
        case status
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        stageImageKey = try container.decode(String.self, forKey: .stageImageKey)
        letterKey = try container.decodeIfPresent(String.self, forKey: .letterKey)
        textStatus = try container.decode(String.self, forKey: .textStatus)
        status = try container.decode(String.self, forKey: .status)

        guard Self.stageImageKeys.contains(stageImageKey) else {
            throw DecodingError.dataCorruptedError(
                forKey: .stageImageKey,
                in: container,
                debugDescription: "unknown stage_image_key"
            )
        }
        guard (1 ... 64).contains(textStatus.count) else {
            throw DecodingError.dataCorruptedError(
                forKey: .textStatus,
                in: container,
                debugDescription: "text_status length"
            )
        }
        guard Self.statuses.contains(status) else {
            throw DecodingError.dataCorruptedError(
                forKey: .status,
                in: container,
                debugDescription: "unknown room status"
            )
        }
    }

    private static let stageImageKeys: Set<String> = ["whelp_image", "formed_image", "awake_image"]
    private static let statuses: Set<String> = ["home", "away", "study", "lost"]
}

struct MemorySummaryDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let type: String
    let summary: String
    let status: String
    let createdAt: Date
    let version: Int
    let tags: [String]
    let salience: Int
    let confidence: Double

    enum CodingKeys: String, CodingKey {
        case id
        case type
        case summary
        case status
        case createdAt = "created_at"
        case version
        case tags
        case salience
        case confidence
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        type = try container.decode(String.self, forKey: .type)
        summary = try container.decode(String.self, forKey: .summary)
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "active"
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt)
            ?? Date(timeIntervalSince1970: 0)
        version = try container.decodeIfPresent(Int.self, forKey: .version) ?? 1
        tags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
        salience = try container.decodeIfPresent(Int.self, forKey: .salience) ?? 0
        confidence = try container.decodeIfPresent(Double.self, forKey: .confidence) ?? 0
    }
}

struct PostcardSummaryDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let text: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case text
        case createdAt = "created_at"
    }
}

struct QuotaEntryDTO: Decodable, Sendable, Equatable {
    let capability: String
    let used: Int
    let limit: Int
    let resetAt: Date

    enum CodingKeys: String, CodingKey {
        case capability
        case used
        case limit
        case resetAt = "reset_at"
    }
}

struct FeatureFlagsDTO: Decodable, Sendable, Equatable {
    let remoteSearch: Bool

    enum CodingKeys: String, CodingKey {
        case remoteSearch = "remote_search"
        case imageFeed = "image_feed"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if container.contains(.imageFeed) {
            throw DecodingError.dataCorruptedError(
                forKey: .imageFeed,
                in: container,
                debugDescription: "image_feed is not public"
            )
        }
        remoteSearch = try container.decodeIfPresent(Bool.self, forKey: .remoteSearch) ?? false
    }
}
