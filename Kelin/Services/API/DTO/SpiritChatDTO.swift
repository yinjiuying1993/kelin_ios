import Foundation

struct OwnSpiritSkillDTO: Decodable, Sendable, Equatable {
    let title: String
    let rankName: String?

    enum CodingKeys: String, CodingKey {
        case title
        case rankName = "rank_name"
    }
}

struct OwnSpiritProfileDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let name: String
    let nickname: String?
    let avatarURL: String?
    let avatarIsDefault: Bool
    let stage: String
    let companionDays: Int
    let inviteCode: String
    let helpCount: Int
    let skills: [OwnSpiritSkillDTO]

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case nickname
        case avatarURL = "avatar_url"
        case avatarIsDefault = "avatar_is_default"
        case stage
        case companionDays = "companion_days"
        case inviteCode = "invite_code"
        case helpCount = "help_count"
        case skills
    }
}

struct SpiritNicknameRequestDTO: Encodable, Equatable {
    let nickname: String
}

struct SpiritAvatarUploadRequestDTO: Encodable, Equatable {
    let contentBase64: String
}

struct SpiritChatListItemDTO: Decodable, Sendable, Equatable {
    let threadID: UUID
    let spiritID: UUID
    let displayName: String
    let avatarURL: String?
    let peerAvailable: Bool
    let text: String
    let createdAt: Date
    let unread: Int

    enum CodingKeys: String, CodingKey {
        case threadID = "thread_id"
        case spiritID = "spirit_id"
        case displayName = "display_name"
        case avatarURL = "avatar_url"
        case peerAvailable = "peer_available"
        case text
        case createdAt = "created_at"
        case unread
    }
}

struct SpiritChatListPageDTO: Decodable, Sendable, Equatable {
    let items: [SpiritChatListItemDTO]
    let unreadTotal: Int
    let hasMore: Bool
    let nextCursor: String?

    enum CodingKeys: String, CodingKey {
        case items
        case unreadTotal = "unread_total"
        case hasMore = "has_more"
        case nextCursor = "next_cursor"
    }
}

struct SpiritChatMessageDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let seq: Int
    let mine: Bool
    let text: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case seq
        case mine
        case text
        case createdAt = "created_at"
    }
}

struct SpiritChatOpenDTO: Decodable, Sendable, Equatable {
    let threadID: UUID?
    let peerAvailable: Bool
    let displayName: String
    let avatarURL: String?
    let ownDisplayName: String
    let ownAvatarURL: String?
    let messages: [SpiritChatMessageDTO]
    let hasMore: Bool
    let nextCursor: String?

    enum CodingKeys: String, CodingKey {
        case threadID = "thread_id"
        case peerAvailable = "peer_available"
        case displayName = "display_name"
        case avatarURL = "avatar_url"
        case ownDisplayName = "own_display_name"
        case ownAvatarURL = "own_avatar_url"
        case messages
        case hasMore = "has_more"
        case nextCursor = "next_cursor"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        threadID = try container.decodeIfPresent(UUID.self, forKey: .threadID)
        peerAvailable = try container.decode(Bool.self, forKey: .peerAvailable)
        displayName = try container.decode(String.self, forKey: .displayName)
        avatarURL = try container.decodeIfPresent(String.self, forKey: .avatarURL)
        ownDisplayName = try container.decode(String.self, forKey: .ownDisplayName)
        ownAvatarURL = try container.decodeIfPresent(String.self, forKey: .ownAvatarURL)
        messages = try container.decode([SpiritChatMessageDTO].self, forKey: .messages)
        hasMore = try container.decodeIfPresent(Bool.self, forKey: .hasMore) ?? false
        nextCursor = try container.decodeIfPresent(String.self, forKey: .nextCursor)
    }
}

struct SpiritChatMessagePageDTO: Decodable, Sendable, Equatable {
    let items: [SpiritChatMessageDTO]
    let hasMore: Bool
    let nextCursor: String?

    enum CodingKeys: String, CodingKey {
        case items
        case hasMore = "has_more"
        case nextCursor = "next_cursor"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        items = try container.decode([SpiritChatMessageDTO].self, forKey: .items)
        hasMore = try container.decodeIfPresent(Bool.self, forKey: .hasMore) ?? false
        nextCursor = try container.decodeIfPresent(String.self, forKey: .nextCursor)
    }
}
