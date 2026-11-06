import Foundation

enum VisitCardDTOCoding {
    static func rejectUnknownKeys<Key: CodingKey>(
        in container: KeyedDecodingContainer<Key>,
        allowed: Set<String>,
        debugDescription: String
    ) throws {
        try MemoryDTOCoding.rejectUnknownKeys(
            in: container,
            allowed: allowed,
            debugDescription: debugDescription
        )
    }
}

struct VisitCardPeerDTO: Decodable, Sendable, Equatable {
    let title: String
    let stage: String

    enum CodingKeys: String, CodingKey {
        case title
        case stage
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try VisitCardDTOCoding.rejectUnknownKeys(
            in: container,
            allowed: ["title", "stage"],
            debugDescription: "visit card peer extra fields"
        )
        title = try container.decode(String.self, forKey: .title)
        stage = try container.decode(String.self, forKey: .stage)
    }
}

struct VisitCardDraftDTO: Decodable, Sendable, Equatable {
    let status: String
    let body: String?
    let voiceKey: String?
    let voiceSeconds: Int?
    let voiceTitle: String?
    let voiceURL: URL?
    let imageKey: String?
    let imageTitle: String?
    let imageCaption: String?
    let imageURL: URL?

    enum CodingKeys: String, CodingKey {
        case status
        case body
        case voiceKey = "voice_key"
        case voiceSeconds = "voice_seconds"
        case voiceTitle = "voice_title"
        case voiceURL = "voice_url"
        case imageKey = "image_key"
        case imageTitle = "image_title"
        case imageCaption = "image_caption"
        case imageURL = "image_url"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try VisitCardDTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.rawValue)),
            debugDescription: "visit card draft extra fields"
        )
        status = try container.decode(String.self, forKey: .status)
        body = try container.decodeIfPresent(String.self, forKey: .body)
        voiceKey = try container.decodeIfPresent(String.self, forKey: .voiceKey)
        voiceSeconds = try container.decodeIfPresent(Int.self, forKey: .voiceSeconds)
        voiceTitle = try container.decodeIfPresent(String.self, forKey: .voiceTitle)
        voiceURL = try container.decodeIfPresent(URL.self, forKey: .voiceURL)
        imageKey = try container.decodeIfPresent(String.self, forKey: .imageKey)
        imageTitle = try container.decodeIfPresent(String.self, forKey: .imageTitle)
        imageCaption = try container.decodeIfPresent(String.self, forKey: .imageCaption)
        imageURL = try container.decodeIfPresent(URL.self, forKey: .imageURL)
    }
}

extension VisitCardDraftDTO.CodingKeys: CaseIterable {}

struct VisitCardUploadRequestDTO: Encodable, Sendable, Equatable {
    let clientID: UUID
    let kind: String
    let mime: String
    let sizeBytes: Int

    enum CodingKeys: String, CodingKey {
        case clientID = "client_id"
        case kind
        case mime
        case sizeBytes = "size_bytes"
    }
}

struct VisitCardUploadDTO: Decodable, Sendable, Equatable {
    let objectKey: String
    let putURL: URL
    let expiresAt: Date

    enum CodingKeys: String, CodingKey {
        case objectKey = "object_key"
        case putURL = "put_url"
        case expiresAt = "expires_at"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try VisitCardDTOCoding.rejectUnknownKeys(
            in: container,
            allowed: ["object_key", "put_url", "expires_at"],
            debugDescription: "visit card upload extra fields"
        )
        objectKey = try container.decode(String.self, forKey: .objectKey)
        putURL = try container.decode(URL.self, forKey: .putURL)
        expiresAt = try container.decode(Date.self, forKey: .expiresAt)
    }
}

struct VisitCardRowDTO: Decodable, Sendable, Equatable {
    let id: UUID
    let kind: String
    let official: Bool
    let unread: Bool
    let occurredAt: Date
    let peer: VisitCardPeerDTO
    let isDefault: Bool
    let body: String?
    let voiceKey: String?
    let voiceSeconds: Int?
    let voiceTitle: String?
    let voiceURL: URL?
    let imageKey: String?
    let imageTitle: String?
    let imageCaption: String?
    let imageURL: URL?
    let replyTitle: String?
    let replyStatus: String?

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case kind
        case official
        case unread
        case occurredAt = "occurred_at"
        case peer
        case isDefault = "is_default"
        case body
        case voiceKey = "voice_key"
        case voiceSeconds = "voice_seconds"
        case voiceTitle = "voice_title"
        case voiceURL = "voice_url"
        case imageKey = "image_key"
        case imageTitle = "image_title"
        case imageCaption = "image_caption"
        case imageURL = "image_url"
        case replyTitle = "reply_title"
        case replyStatus = "reply_status"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try VisitCardDTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.rawValue)),
            debugDescription: "visit card row extra fields"
        )
        id = try container.decode(UUID.self, forKey: .id)
        kind = try container.decode(String.self, forKey: .kind)
        official = try container.decode(Bool.self, forKey: .official)
        unread = try container.decode(Bool.self, forKey: .unread)
        occurredAt = try container.decode(Date.self, forKey: .occurredAt)
        peer = try container.decode(VisitCardPeerDTO.self, forKey: .peer)
        isDefault = try container.decode(Bool.self, forKey: .isDefault)
        body = try container.decodeIfPresent(String.self, forKey: .body)
        voiceKey = try container.decodeIfPresent(String.self, forKey: .voiceKey)
        voiceSeconds = try container.decodeIfPresent(Int.self, forKey: .voiceSeconds)
        voiceTitle = try container.decodeIfPresent(String.self, forKey: .voiceTitle)
        voiceURL = try container.decodeIfPresent(URL.self, forKey: .voiceURL)
        imageKey = try container.decodeIfPresent(String.self, forKey: .imageKey)
        imageTitle = try container.decodeIfPresent(String.self, forKey: .imageTitle)
        imageCaption = try container.decodeIfPresent(String.self, forKey: .imageCaption)
        imageURL = try container.decodeIfPresent(URL.self, forKey: .imageURL)
        replyTitle = try container.decodeIfPresent(String.self, forKey: .replyTitle)
        replyStatus = try container.decodeIfPresent(String.self, forKey: .replyStatus)
    }

    init(
        id: UUID,
        kind: String,
        official: Bool,
        unread: Bool,
        occurredAt: Date,
        peer: VisitCardPeerDTO,
        isDefault: Bool,
        body: String?,
        voiceKey: String?,
        voiceSeconds: Int?,
        voiceTitle: String?,
        voiceURL: URL?,
        imageKey: String?,
        imageTitle: String?,
        imageCaption: String?,
        imageURL: URL?,
        replyTitle: String?,
        replyStatus: String?
    ) {
        self.id = id
        self.kind = kind
        self.official = official
        self.unread = unread
        self.occurredAt = occurredAt
        self.peer = peer
        self.isDefault = isDefault
        self.body = body
        self.voiceKey = voiceKey
        self.voiceSeconds = voiceSeconds
        self.voiceTitle = voiceTitle
        self.voiceURL = voiceURL
        self.imageKey = imageKey
        self.imageTitle = imageTitle
        self.imageCaption = imageCaption
        self.imageURL = imageURL
        self.replyTitle = replyTitle
        self.replyStatus = replyStatus
    }
}

struct VisitCardPageDTO: Decodable, Sendable, Equatable {
    let items: [VisitCardRowDTO]
    let nextCursor: String?
    let hasMore: Bool

    enum CodingKeys: String, CodingKey {
        case items
        case nextCursor = "next_cursor"
        case hasMore = "has_more"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try VisitCardDTOCoding.rejectUnknownKeys(
            in: container,
            allowed: ["items", "next_cursor", "has_more"],
            debugDescription: "visit card page extra fields"
        )
        items = try container.decode([VisitCardRowDTO].self, forKey: .items)
        nextCursor = try container.decodeIfPresent(String.self, forKey: .nextCursor)
        hasMore = try container.decode(Bool.self, forKey: .hasMore)
    }
}

struct VisitCardReplyDTO: Decodable, Sendable, Equatable {
    let body: String?
    let voiceKey: String?
    let voiceSeconds: Int?
    let voiceTitle: String?
    let voiceURL: URL?
    let imageKey: String?
    let imageTitle: String?
    let imageCaption: String?
    let imageURL: URL?

    enum CodingKeys: String, CodingKey, CaseIterable {
        case body
        case voiceKey = "voice_key"
        case voiceSeconds = "voice_seconds"
        case voiceTitle = "voice_title"
        case voiceURL = "voice_url"
        case imageKey = "image_key"
        case imageTitle = "image_title"
        case imageCaption = "image_caption"
        case imageURL = "image_url"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try VisitCardDTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.rawValue)),
            debugDescription: "visit card reply extra fields"
        )
        body = try container.decodeIfPresent(String.self, forKey: .body)
        voiceKey = try container.decodeIfPresent(String.self, forKey: .voiceKey)
        voiceSeconds = try container.decodeIfPresent(Int.self, forKey: .voiceSeconds)
        voiceTitle = try container.decodeIfPresent(String.self, forKey: .voiceTitle)
        voiceURL = try container.decodeIfPresent(URL.self, forKey: .voiceURL)
        imageKey = try container.decodeIfPresent(String.self, forKey: .imageKey)
        imageTitle = try container.decodeIfPresent(String.self, forKey: .imageTitle)
        imageCaption = try container.decodeIfPresent(String.self, forKey: .imageCaption)
        imageURL = try container.decodeIfPresent(URL.self, forKey: .imageURL)
    }
}

struct VisitCardDetailDTO: Decodable, Sendable, Equatable {
    let row: VisitCardRowDTO
    let reply: VisitCardReplyDTO?

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case kind
        case official
        case unread
        case occurredAt = "occurred_at"
        case peer
        case isDefault = "is_default"
        case body
        case voiceKey = "voice_key"
        case voiceSeconds = "voice_seconds"
        case voiceTitle = "voice_title"
        case voiceURL = "voice_url"
        case imageKey = "image_key"
        case imageTitle = "image_title"
        case imageCaption = "image_caption"
        case imageURL = "image_url"
        case replyTitle = "reply_title"
        case replyStatus = "reply_status"
        case reply
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try VisitCardDTOCoding.rejectUnknownKeys(
            in: container,
            allowed: Set(CodingKeys.allCases.map(\.rawValue)),
            debugDescription: "visit card detail extra fields"
        )
        row = VisitCardRowDTO(
            id: try container.decode(UUID.self, forKey: .id),
            kind: try container.decode(String.self, forKey: .kind),
            official: try container.decode(Bool.self, forKey: .official),
            unread: try container.decode(Bool.self, forKey: .unread),
            occurredAt: try container.decode(Date.self, forKey: .occurredAt),
            peer: try container.decode(VisitCardPeerDTO.self, forKey: .peer),
            isDefault: try container.decode(Bool.self, forKey: .isDefault),
            body: try container.decodeIfPresent(String.self, forKey: .body),
            voiceKey: try container.decodeIfPresent(String.self, forKey: .voiceKey),
            voiceSeconds: try container.decodeIfPresent(Int.self, forKey: .voiceSeconds),
            voiceTitle: try container.decodeIfPresent(String.self, forKey: .voiceTitle),
            voiceURL: try container.decodeIfPresent(URL.self, forKey: .voiceURL),
            imageKey: try container.decodeIfPresent(String.self, forKey: .imageKey),
            imageTitle: try container.decodeIfPresent(String.self, forKey: .imageTitle),
            imageCaption: try container.decodeIfPresent(String.self, forKey: .imageCaption),
            imageURL: try container.decodeIfPresent(URL.self, forKey: .imageURL),
            replyTitle: try container.decodeIfPresent(String.self, forKey: .replyTitle),
            replyStatus: try container.decodeIfPresent(String.self, forKey: .replyStatus)
        )
        reply = try container.decodeIfPresent(VisitCardReplyDTO.self, forKey: .reply)
    }
}

struct VisitCardWriteDTO: Encodable, Sendable, Equatable {
    let clientID: UUID
    var body: String?
    var voiceKey: String?
    var voiceSeconds: Int?
    var voiceTitle: String?
    var imageKey: String?
    var imageTitle: String?
    var imageCaption: String?
    var replyTitle: String?

    enum CodingKeys: String, CodingKey {
        case clientID = "client_id"
        case body
        case voiceKey = "voice_key"
        case voiceSeconds = "voice_seconds"
        case voiceTitle = "voice_title"
        case imageKey = "image_key"
        case imageTitle = "image_title"
        case imageCaption = "image_caption"
        case replyTitle = "reply_title"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(clientID, forKey: .clientID)
        try container.encodeIfPresent(body, forKey: .body)
        try container.encodeIfPresent(voiceKey, forKey: .voiceKey)
        try container.encodeIfPresent(voiceSeconds, forKey: .voiceSeconds)
        try container.encodeIfPresent(voiceTitle, forKey: .voiceTitle)
        try container.encodeIfPresent(imageKey, forKey: .imageKey)
        try container.encodeIfPresent(imageTitle, forKey: .imageTitle)
        try container.encodeIfPresent(imageCaption, forKey: .imageCaption)
        try container.encodeIfPresent(replyTitle, forKey: .replyTitle)
    }
}
