import Foundation

protocol WizardRemoteService: Sendable {
    func createPeachBlossom(_ request: WizardBirthChartRequest) async throws -> WizardPeachBlossomReading
    func createZiwei(_ request: WizardBirthChartRequest) async throws -> WizardZiweiReading
    func createDivination(
        clientID: UUID,
        numbers: [Int],
        question: String
    ) async throws -> WizardDivinationReading
    func createTarot(clientID: UUID, question: String) async throws -> WizardTarotReading
    func listReadings(
        kind: WizardReadingKind,
        cursor: String?,
        limit: Int
    ) async throws -> WizardReadingListPage
    func readingDetail(
        id: UUID,
        kind: WizardReadingKind
    ) async throws -> WizardReadingDetail
}

actor APIWizardService: WizardRemoteService {
    private let client: any APIClientProtocol

    init(client: any APIClientProtocol) {
        self.client = client
    }

    func createPeachBlossom(_ request: WizardBirthChartRequest) async throws -> WizardPeachBlossomReading {
        let body = try APIDecoding.encodeBody(WizardMapper.birthChartRequestDTO(request))
        let dto = try await client.send(
            .wizardPeachBlossom(body: body),
            responseType: WizardPeachReadingDTO.self
        )
        return WizardMapper.mapPeach(dto)
    }

    func createZiwei(_ request: WizardBirthChartRequest) async throws -> WizardZiweiReading {
        let body = try APIDecoding.encodeBody(WizardMapper.birthChartRequestDTO(request))
        let dto = try await client.send(
            .wizardZiwei(body: body),
            responseType: WizardZiweiReadingDTO.self
        )
        return WizardMapper.mapZiwei(dto)
    }

    func createDivination(
        clientID: UUID,
        numbers: [Int],
        question: String
    ) async throws -> WizardDivinationReading {
        let body = try APIDecoding.encodeBody(
            WizardDivinationRequestDTO(
                clientID: clientID,
                numbers: numbers,
                question: question
            )
        )
        let dto = try await client.send(
            .wizardDivination(body: body),
            responseType: WizardDivinationReadingDTO.self
        )
        return WizardMapper.mapDivination(dto)
    }

    func createTarot(clientID: UUID, question: String) async throws -> WizardTarotReading {
        let body = try APIDecoding.encodeBody(
            WizardTarotRequestDTO(clientID: clientID, question: question)
        )
        let dto = try await client.send(
            .wizardTarot(body: body),
            responseType: WizardTarotReadingDTO.self
        )
        return WizardMapper.mapTarot(dto)
    }

    func listReadings(
        kind: WizardReadingKind,
        cursor: String?,
        limit: Int
    ) async throws -> WizardReadingListPage {
        let dto = try await client.send(
            .wizardReadings(kind: kind, cursor: cursor, limit: limit),
            responseType: WizardReadingListPageDTO.self
        )
        return WizardMapper.mapList(dto)
    }

    func readingDetail(
        id: UUID,
        kind: WizardReadingKind
    ) async throws -> WizardReadingDetail {
        let endpoint = APIEndpoint.wizardReading(id: id)
        switch kind {
        case .peachBlossom:
            let dto = try await client.send(endpoint, responseType: WizardPeachReadingDTO.self)
            return .peachBlossom(WizardMapper.mapPeach(dto))
        case .ziwei:
            let dto = try await client.send(endpoint, responseType: WizardZiweiReadingDTO.self)
            return .ziwei(WizardMapper.mapZiwei(dto))
        case .divination:
            let dto = try await client.send(endpoint, responseType: WizardDivinationReadingDTO.self)
            return .divination(WizardMapper.mapDivination(dto))
        case .tarot:
            let dto = try await client.send(endpoint, responseType: WizardTarotReadingDTO.self)
            return .tarot(WizardMapper.mapTarot(dto))
        }
    }
}

actor MockWizardService: WizardRemoteService {
    func createPeachBlossom(_ request: WizardBirthChartRequest) async throws -> WizardPeachBlossomReading {
        _ = request
        throw AppError.networkUnavailable
    }

    func createZiwei(_ request: WizardBirthChartRequest) async throws -> WizardZiweiReading {
        _ = request
        throw AppError.networkUnavailable
    }

    func createDivination(
        clientID: UUID,
        numbers: [Int],
        question: String
    ) async throws -> WizardDivinationReading {
        _ = clientID
        _ = numbers
        _ = question
        throw AppError.networkUnavailable
    }

    func createTarot(clientID: UUID, question: String) async throws -> WizardTarotReading {
        _ = clientID
        _ = question
        throw AppError.networkUnavailable
    }

    func listReadings(
        kind: WizardReadingKind,
        cursor: String?,
        limit: Int
    ) async throws -> WizardReadingListPage {
        _ = kind
        _ = cursor
        _ = limit
        return WizardReadingListPage(items: [], nextCursor: nil, hasMore: false)
    }

    func readingDetail(
        id: UUID,
        kind: WizardReadingKind
    ) async throws -> WizardReadingDetail {
        _ = id
        _ = kind
        throw AppError.notFound
    }
}
