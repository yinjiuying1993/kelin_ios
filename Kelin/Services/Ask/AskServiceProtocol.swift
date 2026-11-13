import Foundation

struct AskTurn: Equatable, Hashable, Sendable {
    let role: String
    let text: String
}

struct AskQuestionRecord: Equatable, Sendable {
    let id: UUID
    let question: String
    let spiritName: String
    let spiritID: UUID?
    let official: Bool
    let rankName: String?
    let skillTitle: String
    let rated: Bool
    let rating: String?
    let turns: [AskTurn]

    init(
        id: UUID,
        question: String,
        spiritName: String,
        spiritID: UUID?,
        official: Bool = false,
        rankName: String?,
        skillTitle: String = "",
        rated: Bool,
        rating: String?,
        turns: [AskTurn]
    ) {
        self.id = id
        self.question = question
        self.spiritName = spiritName
        self.spiritID = spiritID
        self.official = official
        self.rankName = rankName
        self.skillTitle = skillTitle
        self.rated = rated
        self.rating = rating
        self.turns = turns
    }
}

struct AskSubmitQuestionResult: Equatable, Sendable {
    let matched: Bool
    let question: AskQuestionRecord?
}

struct AskQuestionListPage: Equatable, Sendable {
    let items: [AskQuestionRecord]
    let nextCursor: String?
    let hasMore: Bool
}

struct SpiritPublicSkill: Equatable, Sendable, Identifiable {
    var id: String { title }
    let title: String
    let rankName: String?
}

struct SpiritPublicProfile: Equatable, Sendable {
    let id: UUID
    let name: String
    let helpCount: Int
    let skills: [SpiritPublicSkill]
    let displayName: String?
    let avatarURL: String?

    init(
        id: UUID,
        name: String,
        helpCount: Int,
        skills: [SpiritPublicSkill],
        displayName: String? = nil,
        avatarURL: String? = nil
    ) {
        self.id = id
        self.name = name
        self.helpCount = helpCount
        self.skills = skills
        self.displayName = displayName
        self.avatarURL = avatarURL
    }
}

protocol AskServiceProtocol: Sendable {
    func submitQuestion(clientID: UUID, text: String) async throws -> AskSubmitQuestionResult
    func fetchRecentQuestions() async throws -> [AskQuestionRecord]
    func listQuestions(view: String, cursor: String?) async throws -> AskQuestionListPage
    func fetchQuestion(questionID: UUID) async throws -> AskQuestionRecord
    func sendFollowUpTurn(questionID: UUID, clientID: UUID, text: String) async throws -> String
    func submitRating(questionID: UUID, clientID: UUID, rating: String) async throws -> String
    func fetchSpiritPublicProfile(spiritID: UUID) async throws -> SpiritPublicProfile
}
