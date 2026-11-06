import Foundation

enum V3PublicContract {
    static let craftVisibilities: Set<String> = ["public", "private"]
    static let askQuestionViews: Set<String> = ["all", "rated", "unrated"]
    static let askRatings: Set<String> = ["不满意", "满意", "非常满意"]
    static let askTurnRoles: Set<String> = ["user", "spirit"]
}

// MARK: - Requests (传艺)

struct CraftSkillWriteRequestDTO: Encodable, Sendable, Equatable {
    let clientID: UUID
    let title: String
    let keywords: [String]
    let description: String
    let referenceLinks: [String]

    enum CodingKeys: String, CodingKey {
        case clientID = "client_id"
        case title
        case keywords
        case description
        case referenceLinks = "reference_links"
    }
}

struct CraftSkillVisibilityRequestDTO: Encodable, Sendable, Equatable {
    let clientID: UUID
    let visibility: String

    enum CodingKeys: String, CodingKey {
        case clientID = "client_id"
        case visibility
    }

    func encode(to encoder: Encoder) throws {
        guard V3PublicContract.craftVisibilities.contains(visibility) else {
            throw AppError.decoding
        }
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(clientID, forKey: .clientID)
        try container.encode(visibility, forKey: .visibility)
    }
}

struct CraftSkillClientIDRequestDTO: Encodable, Sendable, Equatable {
    let clientID: UUID

    enum CodingKeys: String, CodingKey {
        case clientID = "client_id"
    }
}

struct CraftSelfTestTurnRequestDTO: Encodable, Sendable, Equatable {
    let ticket: UUID
    let text: String

    enum CodingKeys: String, CodingKey {
        case ticket
        case text
    }
}

// MARK: - Responses (传艺)

struct CraftSkillListItemDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let title: String
    let visibility: String
    let points: Int
    let rankName: String?
    let pointsToNext: Int
    let atMaxRank: Bool
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case visibility
        case points
        case rankName = "rank_name"
        case pointsToNext = "points_to_next"
        case atMaxRank = "at_max_rank"
        case updatedAt = "updated_at"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown CraftSkillListItem field"
        )
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        visibility = try container.decode(String.self, forKey: .visibility)
        guard V3PublicContract.craftVisibilities.contains(visibility) else {
            throw AppError.decoding
        }
        points = try container.decode(Int.self, forKey: .points)
        rankName = try container.decodeIfPresent(String.self, forKey: .rankName)
        pointsToNext = try container.decode(Int.self, forKey: .pointsToNext)
        atMaxRank = try container.decode(Bool.self, forKey: .atMaxRank)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
    }
}

extension CraftSkillListItemDTO.CodingKeys: CaseIterable {}

struct CraftSkillListPageDTO: Decodable, Sendable, Equatable {
    let totalPoints: Int
    let items: [CraftSkillListItemDTO]
    let nextCursor: String?
    let hasMore: Bool

    enum CodingKeys: String, CodingKey {
        case totalPoints = "total_points"
        case items
        case nextCursor = "next_cursor"
        case hasMore = "has_more"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown CraftSkillListPage field"
        )
        totalPoints = try container.decode(Int.self, forKey: .totalPoints)
        items = try container.decode([CraftSkillListItemDTO].self, forKey: .items)
        nextCursor = try container.decodeIfPresent(String.self, forKey: .nextCursor)
        hasMore = try container.decode(Bool.self, forKey: .hasMore)
    }
}

extension CraftSkillListPageDTO.CodingKeys: CaseIterable {}

struct CraftSkillDetailDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let title: String
    let visibility: String
    let points: Int
    let rankName: String?
    let pointsToNext: Int
    let atMaxRank: Bool
    let updatedAt: Date
    let keywords: [String]
    let description: String
    let referenceLinks: [String]

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case visibility
        case points
        case rankName = "rank_name"
        case pointsToNext = "points_to_next"
        case atMaxRank = "at_max_rank"
        case updatedAt = "updated_at"
        case keywords
        case description
        case referenceLinks = "reference_links"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown CraftSkillDetail field"
        )
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        visibility = try container.decode(String.self, forKey: .visibility)
        guard V3PublicContract.craftVisibilities.contains(visibility) else {
            throw AppError.decoding
        }
        points = try container.decode(Int.self, forKey: .points)
        rankName = try container.decodeIfPresent(String.self, forKey: .rankName)
        pointsToNext = try container.decode(Int.self, forKey: .pointsToNext)
        atMaxRank = try container.decode(Bool.self, forKey: .atMaxRank)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        keywords = try container.decode([String].self, forKey: .keywords)
        description = try container.decode(String.self, forKey: .description)
        referenceLinks = try container.decode([String].self, forKey: .referenceLinks)
    }
}

extension CraftSkillDetailDTO.CodingKeys: CaseIterable {}

struct CraftSkillDeleteResultDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let deleted: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case deleted
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown CraftSkillDeleteResult field"
        )
        id = try container.decode(UUID.self, forKey: .id)
        deleted = try container.decode(Bool.self, forKey: .deleted)
    }
}

extension CraftSkillDeleteResultDTO.CodingKeys: CaseIterable {}

struct CraftSelfTestStartDTO: Decodable, Sendable, Equatable {
    let ticket: UUID
    let expiresAt: Date

    enum CodingKeys: String, CodingKey {
        case ticket
        case expiresAt = "expires_at"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown CraftSelfTestStart field"
        )
        ticket = try container.decode(UUID.self, forKey: .ticket)
        expiresAt = try container.decode(Date.self, forKey: .expiresAt)
    }
}

extension CraftSelfTestStartDTO.CodingKeys: CaseIterable {}

struct CraftSelfTestTurnReplyDTO: Decodable, Sendable, Equatable {
    let reply: String

    enum CodingKeys: String, CodingKey {
        case reply
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown CraftSelfTestTurnReply field"
        )
        reply = try container.decode(String.self, forKey: .reply)
    }
}

extension CraftSelfTestTurnReplyDTO.CodingKeys: CaseIterable {}

struct CraftRedeemStatusDTO: Decodable, Sendable, Equatable {
    let eligible: Bool
    let totalPoints: Int
    let redeemed: Bool

    enum CodingKeys: String, CodingKey {
        case eligible
        case totalPoints = "total_points"
        case redeemed
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown CraftRedeemStatus field"
        )
        eligible = try container.decode(Bool.self, forKey: .eligible)
        totalPoints = try container.decode(Int.self, forKey: .totalPoints)
        redeemed = try container.decode(Bool.self, forKey: .redeemed)
    }
}

extension CraftRedeemStatusDTO.CodingKeys: CaseIterable {}

enum V3DTOCoding {
    static func rejectUnknownKeys<Key: CodingKey>(
        in container: KeyedDecodingContainer<Key>,
        allowed: Set<String>,
        debugDescription: String
    ) throws {
        try MemoryDTOCoding.rejectUnknownKeys(
            in: container,
            allowed: allowed,
            debugDescription: debugDescription
        )
    }
}
