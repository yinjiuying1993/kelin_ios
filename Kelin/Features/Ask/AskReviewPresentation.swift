import Foundation

struct AskReviewSnapshot: Equatable, Sendable {
    let questionID: UUID
    let question: String
    let answerer: String
    let skillTitle: String
    let rankTitle: String
}

enum AskRatingChoice: String, CaseIterable, Equatable, Sendable {
    case unsatisfied
    case satisfied
    case verySatisfied

    var title: String {
        switch self {
        case .unsatisfied:
            String(localized: "不满")
        case .satisfied:
            String(localized: "满意")
        case .verySatisfied:
            String(localized: "非常满意")
        }
    }

    var apiRating: String {
        switch self {
        case .unsatisfied:
            "不满意"
        case .satisfied:
            "满意"
        case .verySatisfied:
            "非常满意"
        }
    }

    init?(apiRating: String) {
        switch apiRating {
        case "不满意":
            self = .unsatisfied
        case "满意":
            self = .satisfied
        case "非常满意":
            self = .verySatisfied
        default:
            return nil
        }
    }

    func hint(for _: String) -> String {
        switch self {
        case .unsatisfied:
            String(localized: "已选中：不满 · 精灵将重新校准解题思绪")
        case .satisfied:
            String(localized: "已选中：满意 · 为精灵沉淀 1 次历练")
        case .verySatisfied:
            String(localized: "已选中：非常满意 · 精灵悟性增长，心契大成")
        }
    }
}

extension AskHistoryItem {
    func asAskRecord() -> AskRecord {
        let tone: AskAnswererTone = switch dotTone {
        case .accent, .pressed:
            .accent
        case .warm:
            .warm
        case .cold, .secondary:
            .cold
        }
        let reviewState: AskReview = switch review {
        case .pending:
            .pending
        case .verySatisfied:
            .pleased(String(localized: "非常满意"))
        case .satisfied:
            .pleased(String(localized: "满意"))
        case .slightlyLacking:
            .pleased(String(localized: "略有欠缺"))
        }
        return AskRecord(
            id: id,
            answerer: answerer,
            tone: tone,
            rankTitle: rankTitle,
            askedAt: askedAt,
            question: question,
            skillTitle: skillTitle,
            review: reviewState
        )
    }
}

extension AskBoard {
    func record(id: String) -> AskRecord? {
        if let match = recent.first(where: { $0.id == id }) {
            return match
        }
        return AskHistoryBoard.sample.items.first(where: { $0.id == id })?.asAskRecord()
    }

    func reviewSnapshot(questionID: String) -> AskReviewSnapshot? {
        guard let record = record(id: questionID) else { return nil }
        return AskReviewSnapshot(record: record, questionID: AskBoard.mockQuestionUUID(for: questionID))
    }

    static func mockQuestionUUID(for sampleID: String) -> UUID {
        switch sampleID {
        case "rain":
            UUID(uuidString: "00000000-0000-4000-8000-000000000001")!
        case "tea", "tea-old":
            UUID(uuidString: "00000000-0000-4000-8000-000000000002")!
        case "notes", "ledger":
            UUID(uuidString: "00000000-0000-4000-8000-000000000003")!
        case "wind":
            UUID(uuidString: "00000000-0000-4000-8000-000000000004")!
        case "ink":
            UUID(uuidString: "00000000-0000-4000-8000-000000000005")!
        case "forest":
            UUID(uuidString: "00000000-0000-4000-8000-000000000006")!
        default:
            UUID(uuidString: "00000000-0000-4000-8000-000000000099")!
        }
    }

    static func answererName(from answerer: String) -> String {
        answerer.replacingOccurrences(of: String(localized: " 为你解答"), with: "")
    }
}

extension AskReviewSnapshot {
    init(record: AskRecord, questionID: UUID) {
        self.questionID = questionID
        self.question = record.question
        self.answerer = record.answerer
        self.skillTitle = record.skillTitle
        self.rankTitle = record.rankTitle
    }
}
