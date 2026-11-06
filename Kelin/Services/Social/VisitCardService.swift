import Foundation

protocol VisitCardServiceProtocol: Sendable {
    func loadDraft() async throws -> VisitCardDraft
    func save(_ write: VisitCardWrite, clientID: UUID) async throws -> VisitCardDraft
    func issueUpload(kind: VisitCardMediaKind, mime: String, sizeBytes: Int, clientID: UUID) async throws -> VisitCardUploadTicket
    func putUpload(_ ticket: VisitCardUploadTicket, data: Data, mime: String, apiBaseURL: URL) async throws
    func list(box: VisitCardBox, cursor: String?, limit: Int) async throws -> SocialPage<VisitCardRow>
    func detail(id: UUID) async throws -> VisitCardDetail
    func reply(cardID: UUID, write: VisitCardWrite, clientID: UUID) async throws -> VisitCardDetail
    func markRead(cardID: UUID, clientID: UUID) async throws
}

actor APIVisitCardService: VisitCardServiceProtocol {
    private let client: any APIClientProtocol

    init(client: any APIClientProtocol) {
        self.client = client
    }

    func loadDraft() async throws -> VisitCardDraft {
        let dto = try await client.send(.get("/visit-card"), responseType: VisitCardDraftDTO.self)
        return try VisitCardMapper.mapDraft(dto)
    }

    func save(_ write: VisitCardWrite, clientID: UUID) async throws -> VisitCardDraft {
        let dto = try await client.send(
            .put("/visit-card", body: try APIDecoding.encodeBody(writeDTO(write, clientID: clientID))),
            responseType: VisitCardDraftDTO.self
        )
        return try VisitCardMapper.mapDraft(dto)
    }

    func issueUpload(
        kind: VisitCardMediaKind,
        mime: String,
        sizeBytes: Int,
        clientID: UUID
    ) async throws -> VisitCardUploadTicket {
        let body = VisitCardUploadRequestDTO(
            clientID: clientID,
            kind: kind.rawValue,
            mime: mime,
            sizeBytes: sizeBytes
        )
        let dto = try await client.send(
            .post("/visit-card/uploads", body: try APIDecoding.encodeBody(body)),
            responseType: VisitCardUploadDTO.self
        )
        return VisitCardMapper.mapUpload(dto)
    }

    func putUpload(_ ticket: VisitCardUploadTicket, data: Data, mime: String, apiBaseURL: URL) async throws {
        guard let url = VisitCardMapper.rewrittenURL(ticket.putURL, apiBaseURL: apiBaseURL) else {
            throw AppError.networkUnavailable
        }
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.httpBody = data
        request.setValue(mime, forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw AppError.networkUnavailable
        }
    }

    func list(box: VisitCardBox, cursor: String?, limit: Int) async throws -> SocialPage<VisitCardRow> {
        let dto = try await client.send(
            .visitCards(box: box.rawValue, cursor: cursor, limit: limit),
            responseType: VisitCardPageDTO.self
        )
        return try VisitCardMapper.mapPage(dto)
    }

    func detail(id: UUID) async throws -> VisitCardDetail {
        let dto = try await client.send(
            .get("/visit-cards/\(id.uuidString.lowercased())"),
            responseType: VisitCardDetailDTO.self
        )
        return try VisitCardMapper.mapDetail(dto)
    }

    func reply(cardID: UUID, write: VisitCardWrite, clientID: UUID) async throws -> VisitCardDetail {
        let dto = try await client.send(
            .post(
                "/visit-cards/\(cardID.uuidString.lowercased())/reply",
                body: try APIDecoding.encodeBody(writeDTO(write, clientID: clientID))
            ),
            responseType: VisitCardDetailDTO.self
        )
        return try VisitCardMapper.mapDetail(dto)
    }

    func markRead(cardID: UUID, clientID: UUID) async throws {
        struct ReadBody: Encodable {
            let clientID: UUID
            enum CodingKeys: String, CodingKey { case clientID = "client_id" }
        }
        struct ReadAck: Decodable, Sendable { let unread: Bool }
        _ = try await client.send(
            .post(
                "/visit-cards/\(cardID.uuidString.lowercased())/read",
                body: try APIDecoding.encodeBody(ReadBody(clientID: clientID))
            ),
            responseType: ReadAck.self
        )
    }

    private func writeDTO(_ write: VisitCardWrite, clientID: UUID) -> VisitCardWriteDTO {
        VisitCardWriteDTO(
            clientID: clientID,
            body: blankToNil(write.body),
            voiceKey: blankToNil(write.voiceKey),
            voiceSeconds: write.voiceSeconds,
            voiceTitle: blankToNil(write.voiceTitle),
            imageKey: blankToNil(write.imageKey),
            imageTitle: blankToNil(write.imageTitle),
            imageCaption: blankToNil(write.imageCaption),
            replyTitle: blankToNil(write.replyTitle)
        )
    }

    private func blankToNil(_ value: String?) -> String? {
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }
}

actor MockVisitCardService: VisitCardServiceProtocol {
    func loadDraft() async throws -> VisitCardDraft {
        VisitCardDraft(status: .empty, body: nil, voice: nil, image: nil)
    }

    func save(_ write: VisitCardWrite, clientID: UUID) async throws -> VisitCardDraft {
        VisitCardDraft(status: write.isEmpty ? .empty : .ready, body: write.body, voice: nil, image: nil)
    }

    func issueUpload(kind: VisitCardMediaKind, mime: String, sizeBytes: Int, clientID: UUID) async throws -> VisitCardUploadTicket {
        throw AppError.notFound
    }

    func putUpload(_ ticket: VisitCardUploadTicket, data: Data, mime: String, apiBaseURL: URL) async throws {
        throw AppError.notFound
    }

    func list(box: VisitCardBox, cursor: String?, limit: Int) async throws -> SocialPage<VisitCardRow> {
        SocialPage(items: [], nextCursor: nil, hasMore: false, snapshotAt: Date())
    }

    func detail(id: UUID) async throws -> VisitCardDetail {
        throw AppError.notFound
    }

    func reply(cardID: UUID, write: VisitCardWrite, clientID: UUID) async throws -> VisitCardDetail {
        throw AppError.notFound
    }

    func markRead(cardID: UUID, clientID: UUID) async throws {}
}
