import Foundation

enum WizardReadingKind: String, Sendable, Equatable, Hashable {
    case peachBlossom = "peach_blossom"
    case ziwei
    case divination
    case tarot

    init?(dtoRawValue: String) {
        self.init(rawValue: dtoRawValue)
    }
}

struct WizardPillars: Equatable, Sendable {
    let year: String
    let month: String
    let day: String
    let hour: String
}

struct WizardPeachBlossomReading: Equatable, Sendable, Identifiable {
    let id: UUID
    let pillars: WizardPillars
    let gender: String
    let calendar: String
    let leapMonth: Bool
    let pattern: String
    let dayMaster: String
    let marriage: String
    let wealth: String
    let career: String
    let createdAt: Date?
}

struct WizardZiweiReading: Equatable, Sendable, Identifiable {
    let id: UUID
    let pillars: WizardPillars
    let gender: String
    let calendar: String
    let leapMonth: Bool
    let marriage: String
    let career: String
    let wealth: String
    let createdAt: Date?
}

struct WizardDivinationReading: Equatable, Sendable, Identifiable {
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
}

struct WizardTarotCard: Equatable, Sendable {
    let position: String
    let name: String
    let isReversed: Bool
}

struct WizardTarotReading: Equatable, Sendable, Identifiable {
    let id: UUID
    let question: String
    let cards: [WizardTarotCard]
    let past: String
    let present: String
    let future: String
    let createdAt: Date?
}

struct WizardReadingListItem: Equatable, Sendable, Identifiable {
    let id: UUID
    let kind: WizardReadingKind
    let createdAt: Date
    let summary: String
}

struct WizardReadingListPage: Equatable, Sendable {
    let items: [WizardReadingListItem]
    let nextCursor: String?
    let hasMore: Bool
}

enum WizardReadingDetail: Equatable, Sendable {
    case peachBlossom(WizardPeachBlossomReading)
    case ziwei(WizardZiweiReading)
    case divination(WizardDivinationReading)
    case tarot(WizardTarotReading)

    var id: UUID {
        switch self {
        case let .peachBlossom(reading):
            reading.id
        case let .ziwei(reading):
            reading.id
        case let .divination(reading):
            reading.id
        case let .tarot(reading):
            reading.id
        }
    }
}

struct WizardTarotRequest: Equatable, Hashable, Sendable {
    let clientID: UUID
    let question: String
}

struct WizardDivinationRequest: Equatable, Hashable, Sendable {
    let clientID: UUID
    let numbers: [Int]
    let question: String
}

struct WizardBirthChartRequest: Equatable, Hashable, Sendable {
    let clientID: UUID
    let calendar: String
    let year: Int
    let month: Int
    let day: Int
    let hour: Int
    let leapMonth: Bool
    let gender: String
}

enum WizardMapper {
    static func mapPillars(_ dto: WizardPillarsDTO) -> WizardPillars {
        WizardPillars(
            year: dto.year,
            month: dto.month,
            day: dto.day,
            hour: dto.hour
        )
    }

    static func mapPeach(_ dto: WizardPeachReadingDTO) -> WizardPeachBlossomReading {
        WizardPeachBlossomReading(
            id: dto.id,
            pillars: mapPillars(dto.pillars),
            gender: dto.gender,
            calendar: dto.calendar,
            leapMonth: dto.leapMonth,
            pattern: dto.pattern,
            dayMaster: dto.dayMaster,
            marriage: dto.marriage,
            wealth: dto.wealth,
            career: dto.career,
            createdAt: dto.createdAt
        )
    }

    static func mapZiwei(_ dto: WizardZiweiReadingDTO) -> WizardZiweiReading {
        WizardZiweiReading(
            id: dto.id,
            pillars: mapPillars(dto.pillars),
            gender: dto.gender,
            calendar: dto.calendar,
            leapMonth: dto.leapMonth,
            marriage: dto.marriage,
            career: dto.career,
            wealth: dto.wealth,
            createdAt: dto.createdAt
        )
    }

    static func mapDivination(_ dto: WizardDivinationReadingDTO) -> WizardDivinationReading {
        WizardDivinationReading(
            id: dto.id,
            upper: dto.upper,
            lower: dto.lower,
            movingLine: dto.movingLine,
            primaryName: dto.primaryName,
            changedName: dto.changedName,
            question: dto.question,
            grade: dto.grade,
            verse: dto.verse,
            answer: dto.answer,
            createdAt: dto.createdAt
        )
    }

    static func mapTarot(_ dto: WizardTarotReadingDTO) -> WizardTarotReading {
        WizardTarotReading(
            id: dto.id,
            question: dto.question,
            cards: dto.cards.map {
                WizardTarotCard(position: $0.position, name: $0.name, isReversed: $0.isReversed)
            },
            past: dto.past,
            present: dto.present,
            future: dto.future,
            createdAt: dto.createdAt
        )
    }

    static func mapList(_ dto: WizardReadingListPageDTO) -> WizardReadingListPage {
        WizardReadingListPage(
            items: dto.items.compactMap { item in
                guard let kind = WizardReadingKind(dtoRawValue: item.kind) else {
                    return nil
                }
                return WizardReadingListItem(
                    id: item.id,
                    kind: kind,
                    createdAt: item.createdAt,
                    summary: item.summary
                )
            },
            nextCursor: dto.nextCursor,
            hasMore: dto.hasMore
        )
    }

    static func birthChartRequestDTO(_ request: WizardBirthChartRequest) -> WizardBirthChartRequestDTO {
        WizardBirthChartRequestDTO(
            clientID: request.clientID,
            calendar: request.calendar,
            year: request.year,
            month: request.month,
            day: request.day,
            hour: request.hour,
            leapMonth: request.leapMonth,
            gender: request.gender
        )
    }
}
