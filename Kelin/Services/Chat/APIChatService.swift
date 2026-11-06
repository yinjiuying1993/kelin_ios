import Foundation

actor APIChatService: ChatServiceProtocol {
    private let client: any APIClientProtocol
    private let apiBaseURL: URL

    init(client: any APIClientProtocol, apiBaseURL: URL) {
        self.client = client
        self.apiBaseURL = apiBaseURL
    }

    func sendMessage(
        clientMessageID: UUID,
        content: String,
        context: ChatSendContext,
        source: ChatMessage.Source,
        overlay: ChatSessionOverlay
    ) async throws -> ChatTurnResult {
        let trimmed = try ChatOutboundRules.validateContent(content)
        _ = overlay
        let request = ChatMapper.makeRequest(
            clientMessageID: clientMessageID,
            content: trimmed,
            context: context,
            source: source.rawValue
        )
        let body = try APIDecoding.encodeBody(request)
        let result = try await client.sendWithMetadata(
            .post("/chat", body: body, timeout: APIEndpoint.chatPOSTTimeout),
            responseType: ChatMutationResultDTO.self
        )
        return try ChatMapper.mapChatTurnResult(
            result.payload,
            serverTime: result.serverTime,
            apiBaseURL: APIServerPreference.baseURL(fallback: apiBaseURL)
        )
    }
}
