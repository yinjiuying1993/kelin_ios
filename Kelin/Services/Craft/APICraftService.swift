import Foundation

actor APICraftService: CraftServiceProtocol {
    private let client: any APIClientProtocol

    init(client: any APIClientProtocol) {
        self.client = client
    }

    func listSkills(cursor: String?) async throws -> CraftSkillPage {
        let dto = try await client.send(
            .craftSkills(cursor: cursor),
            responseType: CraftSkillListPageDTO.self
        )
        return CraftMapper.mapPage(dto)
    }

    func createSkill(
        clientID: UUID,
        title: String,
        keywords: [String],
        description: String,
        referenceLinks: [String]
    ) async throws -> CraftSkillDetailContent {
        let body = try APIDecoding.encodeBody(
            CraftSkillWriteRequestDTO(
                clientID: clientID,
                title: title,
                keywords: keywords,
                description: description,
                referenceLinks: referenceLinks
            )
        )
        let dto = try await client.send(
            .craftSkillCreate(body: body),
            responseType: CraftSkillDetailDTO.self
        )
        return CraftMapper.mapDetail(dto)
    }

    func startSelfTest(craftID: UUID) async throws -> CraftSelfTestSession {
        let dto = try await client.send(
            .craftSelfTestStart(craftID: craftID),
            responseType: CraftSelfTestStartDTO.self
        )
        return CraftSelfTestSession(ticket: dto.ticket, expiresAt: dto.expiresAt)
    }

    func sendSelfTestTurn(ticket: UUID, text: String) async throws -> String {
        let body = try APIDecoding.encodeBody(
            CraftSelfTestTurnRequestDTO(ticket: ticket, text: text)
        )
        let dto = try await client.send(
            .craftSelfTestTurn(body: body),
            responseType: CraftSelfTestTurnReplyDTO.self
        )
        return dto.reply
    }

    func fetchSkill(craftID: UUID) async throws -> CraftSkillDetailContent {
        let dto = try await client.send(
            .craftSkillDetail(craftID: craftID),
            responseType: CraftSkillDetailDTO.self
        )
        return CraftMapper.mapDetail(dto)
    }

    func updateSkill(
        craftID: UUID,
        clientID: UUID,
        title: String,
        keywords: [String],
        description: String,
        referenceLinks: [String]
    ) async throws -> CraftSkillDetailContent {
        let body = try APIDecoding.encodeBody(
            CraftSkillWriteRequestDTO(
                clientID: clientID,
                title: title,
                keywords: keywords,
                description: description,
                referenceLinks: referenceLinks
            )
        )
        let dto = try await client.send(
            .craftSkillPatch(craftID: craftID, body: body),
            responseType: CraftSkillDetailDTO.self
        )
        return CraftMapper.mapDetail(dto)
    }

    func setSkillVisibility(
        craftID: UUID,
        clientID: UUID,
        isPublic: Bool
    ) async throws -> CraftSkillDetailContent {
        let body = try APIDecoding.encodeBody(
            CraftSkillVisibilityRequestDTO(
                clientID: clientID,
                visibility: isPublic ? "public" : "private"
            )
        )
        let dto = try await client.send(
            .craftSkillVisibility(craftID: craftID, body: body),
            responseType: CraftSkillDetailDTO.self
        )
        return CraftMapper.mapDetail(dto)
    }

    func deleteSkill(craftID: UUID, clientID: UUID) async throws {
        let body = try APIDecoding.encodeBody(
            CraftSkillClientIDRequestDTO(clientID: clientID)
        )
        _ = try await client.send(
            .craftSkillDelete(craftID: craftID, body: body),
            responseType: CraftSkillDeleteResultDTO.self
        )
    }

    func fetchRedeemStatus() async throws -> CraftRedeemStatus {
        let dto = try await client.send(
            .craftRedeemStatus(),
            responseType: CraftRedeemStatusDTO.self
        )
        return CraftMapper.mapRedeemStatus(dto)
    }
}
