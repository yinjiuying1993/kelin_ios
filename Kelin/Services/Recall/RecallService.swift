import Foundation

protocol RecallServiceProtocol: Sendable {
    func recallWithFood(clientID: UUID) async throws -> SessionPatch
}

actor APIRecallService: RecallServiceProtocol {
    private let client: any APIClientProtocol

    init(client: any APIClientProtocol) {
        self.client = client
    }

    func recallWithFood(clientID: UUID) async throws -> SessionPatch {
        let result = try await client.sendWithMetadata(
            .post("/recall", body: try APIDecoding.encodeBody(RecallRequestDTO(clientID: clientID))),
            responseType: RecallResultDTO.self
        )
        return try SessionPatchMapper.attachingQuotas(
            try SessionPatchMapper.map(result.payload.patch, serverTime: result.serverTime),
            from: result.payload.quotas
        )
    }
}

struct MockRecallService: RecallServiceProtocol {
    func recallWithFood(clientID: UUID) async throws -> SessionPatch {
        throw AppError.networkUnavailable
    }
}
