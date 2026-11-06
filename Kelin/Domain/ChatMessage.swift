import Foundation

struct MessageSourceRef: Equatable, Sendable, Codable, Identifiable {
    let kind: String
    let title: String
    let memoryID: UUID?
    let url: String?

    var id: String {
        if let memoryID {
            return "\(kind)-\(memoryID.uuidString)"
        }
        if let url {
            return "\(kind)-\(url)"
        }
        return "\(kind)-\(title)"
    }

    init(kind: String, title: String, memoryID: UUID?, url: String? = nil) {
        self.kind = kind
        self.title = title
        self.memoryID = memoryID
        self.url = url
    }
}

struct ChatMessage: Equatable, Sendable, Codable, Identifiable {
    enum Role: String, Codable, Sendable {
        case user
        case spirit
    }

    enum Source: String, Codable, Sendable {
        case text
        case voice
        case onboarding
    }

    enum Status: String, Codable, Sendable {
        case queued
        case sending
        case accepted
        case generated
        case failed
    }

    let id: UUID
    let clientID: UUID
    let role: Role
    let content: String
    let source: Source
    let status: Status
    let sourceRefs: [MessageSourceRef]
    let createdAt: Date
    let speechDurationMs: Int?

    init(
        id: UUID,
        clientID: UUID,
        role: Role,
        content: String,
        source: Source,
        status: Status,
        sourceRefs: [MessageSourceRef] = [],
        createdAt: Date,
        speechDurationMs: Int? = nil
    ) {
        self.id = id
        self.clientID = clientID
        self.role = role
        self.content = content
        self.source = source
        self.status = status
        self.sourceRefs = sourceRefs
        self.createdAt = createdAt
        self.speechDurationMs = speechDurationMs
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        clientID = try container.decode(UUID.self, forKey: .clientID)
        role = try container.decode(Role.self, forKey: .role)
        content = try container.decode(String.self, forKey: .content)
        source = try container.decode(Source.self, forKey: .source)
        status = try container.decode(Status.self, forKey: .status)
        sourceRefs = try container.decodeIfPresent([MessageSourceRef].self, forKey: .sourceRefs) ?? []
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        speechDurationMs = try container.decodeIfPresent(Int.self, forKey: .speechDurationMs)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(clientID, forKey: .clientID)
        try container.encode(role, forKey: .role)
        try container.encode(content, forKey: .content)
        try container.encode(source, forKey: .source)
        try container.encode(status, forKey: .status)
        try container.encode(sourceRefs, forKey: .sourceRefs)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encodeIfPresent(speechDurationMs, forKey: .speechDurationMs)
    }

    func with(
        id: UUID? = nil,
        status: Status? = nil,
        content: String? = nil,
        sourceRefs: [MessageSourceRef]? = nil,
        createdAt: Date? = nil,
        speechDurationMs: Int? = nil
    ) -> ChatMessage {
        ChatMessage(
            id: id ?? self.id,
            clientID: clientID,
            role: role,
            content: content ?? self.content,
            source: source,
            status: status ?? self.status,
            sourceRefs: sourceRefs ?? self.sourceRefs,
            createdAt: createdAt ?? self.createdAt,
            speechDurationMs: speechDurationMs ?? self.speechDurationMs
        )
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case clientID
        case role
        case content
        case source
        case status
        case sourceRefs
        case createdAt
        case speechDurationMs
    }
}

struct MessagesPage: Equatable, Sendable {
    let items: [ChatMessage]
    let nextCursor: String?
    let hasMore: Bool
    let snapshotAt: Date
}
