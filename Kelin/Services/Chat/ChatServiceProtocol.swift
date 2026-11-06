import Foundation

protocol ChatServiceProtocol: Sendable {
    func sendMessage(
        clientMessageID: UUID,
        content: String,
        context: ChatSendContext,
        source: ChatMessage.Source,
        overlay: ChatSessionOverlay
    ) async throws -> ChatTurnResult
}
