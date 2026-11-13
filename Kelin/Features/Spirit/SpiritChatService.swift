import Foundation

protocol SpiritChatRemoteService: Sendable {
    func list(cursor: String?) async throws -> SpiritChatListPage
    func open(spiritID: UUID) async throws -> SpiritChatOpen
    func messages(threadID: UUID, cursor: String?) async throws -> SpiritChatMessagePage
}

actor APISpiritChatService: SpiritChatRemoteService {
    private let client: any APIClientProtocol

    init(client: any APIClientProtocol) {
        self.client = client
    }

    func list(cursor: String?) async throws -> SpiritChatListPage {
        let dto = try await client.send(
            .spiritChats(cursor: cursor),
            responseType: SpiritChatListPageDTO.self
        )
        return SpiritChatMapper.mapList(dto)
    }

    func open(spiritID: UUID) async throws -> SpiritChatOpen {
        let dto = try await client.send(
            .spiritChat(spiritID: spiritID, cursor: nil),
            responseType: SpiritChatOpenDTO.self
        )
        return SpiritChatMapper.mapOpen(dto)
    }

    func messages(threadID: UUID, cursor: String?) async throws -> SpiritChatMessagePage {
        let dto = try await client.send(
            .spiritChatMessages(threadID: threadID, cursor: cursor),
            responseType: SpiritChatMessagePageDTO.self
        )
        return SpiritChatMapper.mapMessages(dto)
    }
}
