import Foundation

enum VisitCardBox: String, Equatable, Sendable {
    case inbox
    case outbox
}

enum VisitCardKind: String, Equatable, Sendable {
    case visit
    case late
}

enum VisitCardReplyStatus: String, Equatable, Sendable {
    case open
    case returned
    case late
}

enum VisitCardDraftStatus: String, Equatable, Sendable {
    case empty
    case ready
}

enum VisitCardMediaKind: String, Equatable, Sendable {
    case voice
    case image
}

struct VisitCardPeer: Equatable, Sendable {
    let title: String
    let stage: SpiritStage
}

struct VisitCardMedia: Equatable, Sendable {
    var key: String?
    var seconds: Int?
    var title: String?
    var caption: String?
    var url: URL?
}

struct VisitCardRow: Equatable, Sendable, Identifiable {
    let id: UUID
    var unread: Bool
    let kind: VisitCardKind
    let official: Bool
    let occurredAt: Date
    let peer: VisitCardPeer
    let isDefault: Bool
    let body: String?
    let voice: VisitCardMedia?
    let image: VisitCardMedia?
    let replyTitle: String?
    let replyStatus: VisitCardReplyStatus?
}

struct VisitCardReply: Equatable, Sendable {
    let body: String?
    let voice: VisitCardMedia?
    let image: VisitCardMedia?
}

struct VisitCardDetail: Equatable, Sendable {
    let row: VisitCardRow
    let reply: VisitCardReply?
}

struct VisitCardDraft: Equatable, Sendable {
    let status: VisitCardDraftStatus
    let body: String?
    let voice: VisitCardMedia?
    let image: VisitCardMedia?
}

struct VisitCardUploadTicket: Equatable, Sendable {
    let objectKey: String
    let putURL: URL
    let expiresAt: Date
}

struct VisitCardWrite: Equatable, Sendable {
    var body: String?
    var voiceKey: String?
    var voiceSeconds: Int?
    var voiceTitle: String?
    var imageKey: String?
    var imageTitle: String?
    var imageCaption: String?
    var replyTitle: String?

    var isEmpty: Bool {
        let text = body?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return text.isEmpty && voiceKey == nil && imageKey == nil
    }
}
