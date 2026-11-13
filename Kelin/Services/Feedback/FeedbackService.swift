import Foundation

struct FeedbackSubmitRequestDTO: Encodable, Sendable, Equatable {
    let clientID: UUID
    let text: String

    enum CodingKeys: String, CodingKey {
        case clientID = "client_id"
        case text
    }
}

struct FeedbackSubmitResultDTO: Decodable, Sendable, Equatable {
    let id: UUID

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try V3DTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.stringValue)),
            debugDescription: "unknown FeedbackSubmitResult field"
        )
        id = try container.decode(UUID.self, forKey: .id)
    }
}

enum FeedbackClientIDDecision: Equatable, Sendable {
    case reuse
    case rotate
}

enum FeedbackSubmissionRules {
    static let maxUnicodeScalars = 1000
    static let idempotencyRetryDelay: Duration = .milliseconds(500)

    static func normalizedText(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func unicodeScalarCount(_ text: String) -> Int {
        text.unicodeScalars.count
    }

    static func canSubmit(_ raw: String) -> Bool {
        let count = unicodeScalarCount(normalizedText(raw))
        return (1...maxUnicodeScalars).contains(count)
    }

    /// 上一次提交之后，下一次是否必须换 `client_id`。
    static func clientIDDecision(after error: AppError, textChanged: Bool) -> FeedbackClientIDDecision {
        switch error {
        case .idempotencyConflict:
            return .rotate
        case .moderationRejected where textChanged:
            return .rotate
        default:
            return .reuse
        }
    }
}

protocol FeedbackServiceProtocol: Sendable {
    func submit(clientID: UUID, text: String) async throws -> UUID
}

actor APIFeedbackService: FeedbackServiceProtocol {
    private let client: any APIClientProtocol

    init(client: any APIClientProtocol) {
        self.client = client
    }

    func submit(clientID: UUID, text: String) async throws -> UUID {
        let result = try await client.send(
            .post(
                "/feedback",
                body: try APIDecoding.encodeBody(
                    FeedbackSubmitRequestDTO(clientID: clientID, text: text)
                )
            ),
            responseType: FeedbackSubmitResultDTO.self
        )
        return result.id
    }
}

struct MockFeedbackService: FeedbackServiceProtocol {
    func submit(clientID: UUID, text: String) async throws -> UUID {
        throw AppError.networkUnavailable
    }
}
