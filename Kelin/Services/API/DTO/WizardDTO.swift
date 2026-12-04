import Foundation

enum WizardReadingKindDTO: String, Sendable, Equatable {
    case peachBlossom = "peach_blossom"
    case ziwei
    case divination
    case tarot
}

// MARK: - Requests

struct WizardBirthChartRequestDTO: Encodable, Sendable, Equatable {
    let clientID: UUID
    let calendar: String
    let year: Int
    let month: Int
    let day: Int
    let hour: Int
    let leapMonth: Bool
    let gender: String

    enum CodingKeys: String, CodingKey {
        case clientID = "client_id"
        case calendar
        case year
        case month
        case day
        case hour
        case leapMonth = "leap_month"
        case gender
    }
}

struct WizardDivinationRequestDTO: Encodable, Sendable, Equatable {
    let clientID: UUID
    let numbers: [Int]
    let question: String

    enum CodingKeys: String, CodingKey {
        case clientID = "client_id"
        case numbers
        case question
    }
}

struct WizardTarotRequestDTO: Encodable, Sendable, Equatable {
    let clientID: UUID
    let question: String

    enum CodingKeys: String, CodingKey {
        case clientID = "client_id"
        case question
    }
}

// MARK: - Shared response pieces

struct WizardPillarsDTO: Decodable, Sendable, Equatable {
    let year: String
    let month: String
    let day: String
    let hour: String
}

// MARK: - Write / detail responses

struct WizardPeachReadingDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let pillars: WizardPillarsDTO
    let gender: String
    let calendar: String
    let leapMonth: Bool
    let pattern: String
    let dayMaster: String
    let marriage: String
    let wealth: String
    let career: String
    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case pillars
        case gender
        case calendar
        case leapMonth = "leap_month"
        case pattern
        case dayMaster = "day_master"
        case marriage
        case wealth
        case career
        case createdAt = "created_at"
    }
}

struct WizardZiweiReadingDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let pillars: WizardPillarsDTO
    let gender: String
    let calendar: String
    let leapMonth: Bool
    let marriage: String
    let career: String
    let wealth: String
    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case pillars
        case gender
        case calendar
        case leapMonth = "leap_month"
        case marriage
        case career
        case wealth
        case createdAt = "created_at"
    }
}

struct WizardDivinationReadingDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let upper: Int
    let lower: Int
    let movingLine: Int
    let primaryName: String
    let changedName: String
    let question: String
    let grade: String
    let verse: String
    let answer: String
    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case upper
        case lower
        case movingLine = "moving_line"
        case primaryName = "primary_name"
        case changedName = "changed_name"
        case question
        case grade
        case verse
        case answer
        case createdAt = "created_at"
    }
}

struct WizardTarotCardDTO: Decodable, Sendable, Equatable {
    let position: String
    let name: String
    let isReversed: Bool

    enum CodingKeys: String, CodingKey {
        case position
        case name
        case isReversed = "reversed"
    }
}

struct WizardTarotReadingDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let question: String
    let cards: [WizardTarotCardDTO]
    let past: String
    let present: String
    let future: String
    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case question
        case cards
        case past
        case present
        case future
        case createdAt = "created_at"
    }
}

// MARK: - List

struct WizardReadingListItemDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let kind: String
    let createdAt: Date
    let summary: String

    enum CodingKeys: String, CodingKey {
        case id
        case kind
        case createdAt = "created_at"
        case summary
    }
}

struct WizardReadingListPageDTO: Decodable, Sendable, Equatable {
    let items: [WizardReadingListItemDTO]
    let nextCursor: String?
    let hasMore: Bool

    enum CodingKeys: String, CodingKey {
        case items
        case nextCursor = "next_cursor"
        case hasMore = "has_more"
    }
}
