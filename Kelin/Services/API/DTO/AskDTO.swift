import Foundation

// MARK: - Requests (问艺)

struct AskSubmitQuestionRequestDTO: Encodable, Sendable, Equatable {
    let clientID: UUID
    let text: String

    enum CodingKeys: String, CodingKey {
        case clientID = "client_id"
        case text
    }
}

struct AskFollowUpTurnRequestDTO: Encodable, Sendable, Equatable {
    let clientID: UUID
    let text: String

    enum CodingKeys: String, CodingKey {
        case clientID = "client_id"
        case text
    }
}

struct AskRatingRequestDTO: Encodable, Sendable, Equatable {
    let clientID: UUID
    let rating: String

    enum CodingKeys: String, CodingKey {
        case clientID = "client_id"
        case rating
    }

    func encode(to encoder: Encoder) throws {
        guard V3PublicContract.askRatings.contains(rating) else {
            throw AppError.decoding
        }
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(clientID, forKey: .clientID)
        try container.encode(rating, forKey: .rating)
    }
}

// MARK: - Shared

struct AskTurnDTO: Decodable, Sendable, Equatable {
    let role: String
    let text: String

    enum CodingKeys: String, CodingKey {
        case role
        case text
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown AskTurn field"
        )
        role = try container.decode(String.self, forKey: .role)
        guard V3PublicContract.askTurnRoles.contains(role) else {
            throw AppError.decoding
        }
        text = try container.decode(String.self, forKey: .text)
    }
}

extension AskTurnDTO.CodingKeys: CaseIterable {}

struct AskQuestionRecordDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let question: String
    let spiritName: String
    let spiritID: UUID?
    let official: Bool
    let rankName: String?
    let skillTitle: String?
    let rated: Bool
    let rating: String?
    let turns: [AskTurnDTO]?

    enum CodingKeys: String, CodingKey {
        case id
        case question
        case spiritName = "spirit_name"
        case spiritID = "spirit_id"
        case official
        case rankName = "rank_name"
        case skillTitle = "skill_title"
        case rated
        case rating
        case turns
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown AskQuestionRecord field"
        )
        id = try container.decode(UUID.self, forKey: .id)
        question = try container.decode(String.self, forKey: .question)
        spiritName = try container.decode(String.self, forKey: .spiritName)
        spiritID = try container.decodeIfPresent(UUID.self, forKey: .spiritID)
        official = try container.decodeIfPresent(Bool.self, forKey: .official) ?? false
        rankName = try container.decodeIfPresent(String.self, forKey: .rankName)
        skillTitle = try container.decodeIfPresent(String.self, forKey: .skillTitle)
        rated = try container.decode(Bool.self, forKey: .rated)
        rating = try container.decodeIfPresent(String.self, forKey: .rating)
        if let rating, !V3PublicContract.askRatings.contains(rating) {
            throw AppError.decoding
        }
        turns = try container.decodeIfPresent([AskTurnDTO].self, forKey: .turns)
    }
}

extension AskQuestionRecordDTO.CodingKeys: CaseIterable {}

struct AskSubmitQuestionResultDTO: Decodable, Sendable, Equatable {
    let matched: Bool
    let question: AskQuestionRecordDTO?

    enum CodingKeys: String, CodingKey {
        case matched
        case question
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown AskSubmitQuestionResult field"
        )
        matched = try container.decode(Bool.self, forKey: .matched)
        question = try container.decodeIfPresent(AskQuestionRecordDTO.self, forKey: .question)
    }
}

extension AskSubmitQuestionResultDTO.CodingKeys: CaseIterable {}

struct AskQuestionListPageDTO: Decodable, Sendable, Equatable {
    let items: [AskQuestionRecordDTO]
    let nextCursor: String?
    let hasMore: Bool

    enum CodingKeys: String, CodingKey {
        case items
        case nextCursor = "next_cursor"
        case hasMore = "has_more"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown AskQuestionListPage field"
        )
        items = try container.decode([AskQuestionRecordDTO].self, forKey: .items)
        nextCursor = try container.decodeIfPresent(String.self, forKey: .nextCursor)
        hasMore = try container.decode(Bool.self, forKey: .hasMore)
    }
}

extension AskQuestionListPageDTO.CodingKeys: CaseIterable {}

struct AskRecentQuestionsDTO: Decodable, Sendable, Equatable {
    let items: [AskQuestionRecordDTO]

    enum CodingKeys: String, CodingKey {
        case items
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown AskRecentQuestions field"
        )
        items = try container.decode([AskQuestionRecordDTO].self, forKey: .items)
    }
}

extension AskRecentQuestionsDTO.CodingKeys: CaseIterable {}

struct AskFollowUpTurnResultDTO: Decodable, Sendable, Equatable {
    let questionID: UUID
    let reply: String

    enum CodingKeys: String, CodingKey {
        case questionID = "question_id"
        case reply
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown AskFollowUpTurnResult field"
        )
        questionID = try container.decode(UUID.self, forKey: .questionID)
        reply = try container.decode(String.self, forKey: .reply)
    }
}

extension AskFollowUpTurnResultDTO.CodingKeys: CaseIterable {}

struct AskRatingResultDTO: Decodable, Sendable, Equatable {
    let questionID: UUID
    let rating: String

    enum CodingKeys: String, CodingKey {
        case questionID = "question_id"
        case rating
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown AskRatingResult field"
        )
        questionID = try container.decode(UUID.self, forKey: .questionID)
        rating = try container.decode(String.self, forKey: .rating)
        guard V3PublicContract.askRatings.contains(rating) else {
            throw AppError.decoding
        }
    }
}

extension AskRatingResultDTO.CodingKeys: CaseIterable {}

struct AskHelpedItemDTO: Decodable, Sendable, Equatable {
    let spiritName: String
    let helpCount: Int

    enum CodingKeys: String, CodingKey {
        case spiritName = "spirit_name"
        case helpCount = "help_count"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown AskHelpedItem field"
        )
        spiritName = try container.decode(String.self, forKey: .spiritName)
        helpCount = try container.decode(Int.self, forKey: .helpCount)
    }
}

extension AskHelpedItemDTO.CodingKeys: CaseIterable {}

struct AskHelpedResultDTO: Decodable, Sendable, Equatable {
    let item: AskHelpedItemDTO?

    enum CodingKeys: String, CodingKey {
        case item
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown AskHelpedResult field"
        )
        item = try container.decodeIfPresent(AskHelpedItemDTO.self, forKey: .item)
    }
}

extension AskHelpedResultDTO.CodingKeys: CaseIterable {}

struct SpiritPublicSkillDTO: Decodable, Sendable, Equatable {
    let title: String
    let rankName: String?

    enum CodingKeys: String, CodingKey {
        case title
        case rankName = "rank_name"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown SpiritPublicSkill field"
        )
        title = try container.decode(String.self, forKey: .title)
        rankName = try container.decodeIfPresent(String.self, forKey: .rankName)
    }
}

extension SpiritPublicSkillDTO.CodingKeys: CaseIterable {}

struct SpiritPublicProfileDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let name: String
    let helpCount: Int
    let skills: [SpiritPublicSkillDTO]
    let displayName: String?
    let avatarURL: String?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case helpCount = "help_count"
        case skills
        case displayName = "display_name"
        case avatarURL = "avatar_url"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        helpCount = try container.decode(Int.self, forKey: .helpCount)
        skills = try container.decode([SpiritPublicSkillDTO].self, forKey: .skills)
        displayName = try container.decodeIfPresent(String.self, forKey: .displayName)
        avatarURL = try container.decodeIfPresent(String.self, forKey: .avatarURL)
    }
}

extension SpiritPublicProfileDTO.CodingKeys: CaseIterable {}
