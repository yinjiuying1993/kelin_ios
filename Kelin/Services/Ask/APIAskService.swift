import Foundation

actor APIAskService: AskServiceProtocol {
    private let client: any APIClientProtocol

    init(client: any APIClientProtocol) {
        self.client = client
    }

    func submitQuestion(clientID: UUID, text: String) async throws -> AskSubmitQuestionResult {
        let body = try APIDecoding.encodeBody(AskSubmitQuestionRequestDTO(clientID: clientID, text: text))
        let dto = try await client.send(
            .askSubmitQuestion(body: body),
            responseType: AskSubmitQuestionResultDTO.self
        )
        return AskMapper.mapSubmitResult(dto)
    }

    func fetchRecentQuestions() async throws -> [AskQuestionRecord] {
        let dto = try await client.send(
            .askRecentQuestions(),
            responseType: AskRecentQuestionsDTO.self
        )
        return AskMapper.mapRecent(dto)
    }

    func listQuestions(view: String, cursor: String?) async throws -> AskQuestionListPage {
        let dto = try await client.send(
            try .askQuestions(view: view, cursor: cursor),
            responseType: AskQuestionListPageDTO.self
        )
        return AskMapper.mapListPage(dto)
    }

    func fetchQuestion(questionID: UUID) async throws -> AskQuestionRecord {
        let dto = try await client.send(
            .askQuestionDetail(questionID: questionID),
            responseType: AskQuestionRecordDTO.self
        )
        return AskMapper.mapQuestionRecord(dto)
    }

    func sendFollowUpTurn(questionID: UUID, clientID: UUID, text: String) async throws -> String {
        let body = try APIDecoding.encodeBody(
            AskFollowUpTurnRequestDTO(clientID: clientID, text: text)
        )
        let dto = try await client.send(
            .askQuestionTurn(questionID: questionID, body: body),
            responseType: AskFollowUpTurnResultDTO.self
        )
        return dto.reply
    }

    func submitRating(questionID: UUID, clientID: UUID, rating: String) async throws -> String {
        let body = try APIDecoding.encodeBody(
            AskRatingRequestDTO(clientID: clientID, rating: rating)
        )
        let dto = try await client.send(
            .askQuestionRating(questionID: questionID, body: body),
            responseType: AskRatingResultDTO.self
        )
        return dto.rating
    }

    func fetchSpiritPublicProfile(spiritID: UUID) async throws -> SpiritPublicProfile {
        let dto = try await client.send(
            .spiritPublicProfile(spiritID: spiritID),
            responseType: SpiritPublicProfileDTO.self
        )
        return AskMapper.mapSpiritPublicProfile(dto)
    }
}
