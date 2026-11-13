import Foundation

struct SpiritChatPendingSend: Equatable, Sendable, Identifiable {
    var id: UUID { clientID }
    let clientID: UUID
    let peerSpiritID: UUID
    let text: String
}

struct SpiritChatDelivery: Equatable, Sendable {
    let clientID: UUID
    let messageID: UUID
    let threadID: UUID?
    let seq: Int
    let text: String
    let createdAt: Date
    let peerSpiritID: UUID
    let displayName: String
    let avatarURL: String?
    let available: Bool
}

enum SpiritChatAck: Equatable, Sendable {
    case delivered(SpiritChatDelivery)
    case rejected(clientID: UUID, code: String)
}

struct SpiritChatSendFeedback: Equatable, Sendable {
    let draft: String
    let notice: String
}

enum SpiritChatSendRules {
    static func frame(for send: SpiritChatPendingSend) -> String? {
        guard SpiritChatComposer.canSend(send.text) else { return nil }
        let trimmed = send.text.trimmingCharacters(in: .whitespacesAndNewlines)
        let object: [String: Any] = [
            "type": "message.send",
            "data": [
                "client_id": send.clientID.uuidString.lowercased(),
                "peer_spirit_id": send.peerSpiritID.uuidString.lowercased(),
                "text": trimmed,
            ],
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]),
              let text = String(data: data, encoding: .utf8)
        else {
            return nil
        }
        return text
    }

    static func replays(_ code: String) -> Bool {
        switch code {
        case "IDEMPOTENCY_IN_PROGRESS", "PROVIDER_TIMEOUT", "DEPENDENCY_UNAVAILABLE":
            true
        default:
            false
        }
    }

    static func ack(from text: String) -> SpiritChatAck? {
        guard let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              object["type"] as? String == "message.ack",
              let eventID = object["event_id"] as? String,
              let clientID = UUID(uuidString: eventID)
        else {
            return nil
        }
        let payload = object["data"] as? [String: Any] ?? [:]
        if let code = errorCode(in: payload) {
            return .rejected(clientID: clientID, code: code)
        }
        guard let messageID = uuid(payload["message_id"]),
              let seq = intValue(payload["seq"]),
              let body = payload["text"] as? String,
              let createdAt = date(payload["created_at"] as? String),
              let peerSpiritID = uuid(payload["peer_spirit_id"]),
              let displayName = payload["display_name"] as? String
        else {
            return nil
        }
        return .delivered(
            SpiritChatDelivery(
                clientID: clientID,
                messageID: messageID,
                threadID: uuid(object["thread_id"]),
                seq: seq,
                text: body,
                createdAt: createdAt,
                peerSpiritID: peerSpiritID,
                displayName: displayName,
                avatarURL: payload["avatar_url"] as? String,
                available: payload["available"] as? Bool ?? true
            )
        )
    }

    static func listItem(from delivery: SpiritChatDelivery, unread: Int = 0) -> SpiritChatListItem? {
        guard let threadID = delivery.threadID else { return nil }
        return SpiritChatListItem(
            threadID: threadID,
            spiritID: delivery.peerSpiritID,
            displayName: delivery.displayName,
            avatarURL: delivery.avatarURL,
            peerAvailable: delivery.available,
            text: delivery.text,
            createdAt: delivery.createdAt,
            unread: unread
        )
    }

    static func notice(for code: String) -> String {
        if code == "MODERATION_REJECTED" {
            return String(localized: "这句话不能发")
        }
        return String(localized: "这次没有送出")
    }

    private static func errorCode(in payload: [String: Any]) -> String? {
        if let error = payload["error"] as? [String: Any], let code = error["code"] as? String, !code.isEmpty {
            return code
        }
        return nil
    }

    private static func intValue(_ value: Any?) -> Int? {
        if let int = value as? Int {
            return int
        }
        if let number = value as? NSNumber {
            return number.intValue
        }
        return nil
    }

    private static func uuid(_ value: Any?) -> UUID? {
        guard let string = value as? String else { return nil }
        return UUID(uuidString: string)
    }

    private static func date(_ value: String?) -> Date? {
        guard let value else { return nil }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: value) {
            return date
        }
        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        return standard.date(from: value)
    }
}

struct SpiritChatThreadReadUpdate: Equatable, Sendable {
    let threadID: UUID
    let unread: Int
}

enum SpiritChatReadRules {
    static func frame(threadID: UUID) -> String? {
        let object: [String: Any] = [
            "type": "thread.read",
            "data": [
                "thread_id": threadID.uuidString.lowercased(),
            ],
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]),
              let text = String(data: data, encoding: .utf8)
        else {
            return nil
        }
        return text
    }

    static func update(from text: String) -> SpiritChatThreadReadUpdate? {
        guard let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              object["type"] as? String == "thread.updated"
        else {
            return nil
        }
        let payload = object["data"] as? [String: Any] ?? [:]
        if payload["hidden"] as? Bool == true {
            return nil
        }
        guard let threadID = uuid(object["thread_id"]) ?? uuid(payload["thread_id"]),
              let unread = intValue(payload["unread"])
        else {
            return nil
        }
        return SpiritChatThreadReadUpdate(threadID: threadID, unread: unread)
    }

    private static func intValue(_ value: Any?) -> Int? {
        if let int = value as? Int {
            return int
        }
        if let number = value as? NSNumber {
            return number.intValue
        }
        return nil
    }

    private static func uuid(_ value: Any?) -> UUID? {
        guard let string = value as? String else { return nil }
        return UUID(uuidString: string)
    }
}

struct SpiritChatReadGate {
    private(set) var visibleThreadID: UUID?
    private var sentForCurrentSocket = false

    mutating func prepareShow(threadID: UUID) {
        if visibleThreadID != threadID {
            visibleThreadID = threadID
            sentForCurrentSocket = false
        }
    }

    mutating func hide() {
        visibleThreadID = nil
        sentForCurrentSocket = false
    }

    mutating func consumeSendOpportunity(socketOpen: Bool, isReconnect: Bool) -> UUID? {
        guard socketOpen, let visibleThreadID else { return nil }
        if sentForCurrentSocket && !isReconnect {
            return nil
        }
        sentForCurrentSocket = true
        return visibleThreadID
    }
}

struct SpiritChatPendingClear: Equatable, Sendable, Identifiable {
    var id: UUID { clientID }
    let clientID: UUID
    let threadID: UUID
}

struct SpiritChatThreadReveal: Equatable, Sendable {
    let threadID: UUID
    let spiritID: UUID
    let displayName: String
    let avatarURL: String?
    let available: Bool
    let text: String
    let unread: Int
    let createdAt: Date?
}

enum SpiritChatVisibilityEvent: Equatable, Sendable {
    case hidden(UUID)
    case revealed(SpiritChatThreadReveal)
}

enum SpiritChatClearRules {
    static func pending(threadID: UUID, clientID: UUID = UUID(), confirmed: Bool) -> SpiritChatPendingClear? {
        guard confirmed else { return nil }
        return SpiritChatPendingClear(clientID: clientID, threadID: threadID)
    }

    static func frame(for clear: SpiritChatPendingClear) -> String? {
        let object: [String: Any] = [
            "type": "thread.clear",
            "data": [
                "client_id": clear.clientID.uuidString.lowercased(),
                "thread_id": clear.threadID.uuidString.lowercased(),
            ],
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]),
              let text = String(data: data, encoding: .utf8)
        else {
            return nil
        }
        return text
    }

    static func visibility(from text: String) -> SpiritChatVisibilityEvent? {
        guard let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              object["type"] as? String == "thread.updated"
        else {
            return nil
        }
        let payload = object["data"] as? [String: Any] ?? [:]
        guard let threadID = uuid(object["thread_id"]) ?? uuid(payload["thread_id"]) else {
            return nil
        }
        if payload["hidden"] as? Bool == true {
            return .hidden(threadID)
        }
        guard let spiritID = uuid(payload["peer_spirit_id"]),
              let displayName = payload["display_name"] as? String,
              let body = payload["text"] as? String,
              let unread = intValue(payload["unread"])
        else {
            return nil
        }
        return .revealed(
            SpiritChatThreadReveal(
                threadID: threadID,
                spiritID: spiritID,
                displayName: displayName,
                avatarURL: payload["avatar_url"] as? String,
                available: payload["available"] as? Bool ?? true,
                text: body,
                unread: unread,
                createdAt: date(payload["created_at"] as? String)
            )
        )
    }

    private static func intValue(_ value: Any?) -> Int? {
        if let int = value as? Int {
            return int
        }
        if let number = value as? NSNumber {
            return number.intValue
        }
        return nil
    }

    private static func uuid(_ value: Any?) -> UUID? {
        guard let string = value as? String else { return nil }
        return UUID(uuidString: string)
    }

    private static func date(_ value: String?) -> Date? {
        guard let value else { return nil }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: value) {
            return date
        }
        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        return standard.date(from: value)
    }
}

struct SpiritChatProfileUpdate: Equatable, Sendable {
    let threadID: UUID
    let peerSpiritID: UUID?
    let displayName: String?
    let avatarURL: String?
    let includesAvatarURL: Bool
    let available: Bool?
    let ownAvatarURL: String?
    let includesOwnAvatarURL: Bool
    let previewText: String?
}

enum SpiritChatProfileRules {
    static func update(from text: String) -> SpiritChatProfileUpdate? {
        guard let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              object["type"] as? String == "thread.updated"
        else {
            return nil
        }
        let payload = object["data"] as? [String: Any] ?? [:]
        if payload["hidden"] as? Bool == true {
            return nil
        }
        guard let threadID = uuid(object["thread_id"]) ?? uuid(payload["thread_id"]) else {
            return nil
        }
        let displayName = payload["display_name"] as? String
        let includesAvatarURL = payload.keys.contains("avatar_url")
        let includesOwnAvatarURL = payload.keys.contains("own_avatar_url")
        let available = payload["available"] as? Bool
        let peerSpiritID = uuid(payload["peer_spirit_id"])
        let previewText = (payload["text"] as? String).flatMap { text in
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
        let hasProfile = peerSpiritID != nil
            || !(displayName?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
            || includesAvatarURL
            || includesOwnAvatarURL
            || available != nil
            || previewText != nil
        guard hasProfile else { return nil }
        return SpiritChatProfileUpdate(
            threadID: threadID,
            peerSpiritID: peerSpiritID,
            displayName: displayName,
            avatarURL: payload["avatar_url"] as? String,
            includesAvatarURL: includesAvatarURL,
            available: available,
            ownAvatarURL: payload["own_avatar_url"] as? String,
            includesOwnAvatarURL: includesOwnAvatarURL,
            previewText: previewText
        )
    }

    private static func uuid(_ value: Any?) -> UUID? {
        guard let string = value as? String else { return nil }
        return UUID(uuidString: string)
    }
}

struct SpiritChatIncomingMessage: Equatable, Sendable, Identifiable {
    var id: UUID { message.id }
    let threadID: UUID
    let message: SpiritChatMessage
}

enum SpiritChatIncomingRules {
    static func created(from text: String) -> SpiritChatIncomingMessage? {
        guard let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              object["type"] as? String == "message.created"
        else {
            return nil
        }
        let payload = object["data"] as? [String: Any] ?? [:]
        guard let threadID = uuid(object["thread_id"]) ?? uuid(payload["thread_id"]),
              let messageID = uuid(payload["message_id"]),
              let seq = intValue(payload["seq"]),
              let body = payload["text"] as? String
        else {
            return nil
        }
        return SpiritChatIncomingMessage(
            threadID: threadID,
            message: SpiritChatMessage(
                id: messageID,
                seq: seq,
                mine: payload["mine"] as? Bool ?? false,
                text: body,
                createdAt: .distantPast,
                hasServerTime: false
            )
        )
    }

    private static func intValue(_ value: Any?) -> Int? {
        if let int = value as? Int {
            return int
        }
        if let number = value as? NSNumber {
            return number.intValue
        }
        return nil
    }

    private static func uuid(_ value: Any?) -> UUID? {
        guard let string = value as? String else { return nil }
        return UUID(uuidString: string)
    }
}

struct SpiritChatClearQueue {
    private(set) var pending: [SpiritChatPendingClear] = []

    mutating func stage(_ clear: SpiritChatPendingClear) -> SpiritChatPendingClear {
        if let existing = pending.first(where: { $0.threadID == clear.threadID }) {
            return existing
        }
        pending.append(clear)
        return clear
    }

    mutating func finish(threadID: UUID) -> [UUID] {
        let identifiers = pending.filter { $0.threadID == threadID }.map(\.clientID)
        pending.removeAll { $0.threadID == threadID }
        return identifiers
    }
}

struct SpiritChatSendQueue {
    private(set) var pending: [SpiritChatPendingSend] = []

    mutating func stage(_ send: SpiritChatPendingSend) -> Bool {
        guard SpiritChatSendRules.frame(for: send) != nil else { return false }
        guard !pending.contains(where: { $0.clientID == send.clientID }) else { return false }
        pending.append(send)
        return true
    }

    func send(clientID: UUID) -> SpiritChatPendingSend? {
        pending.first { $0.clientID == clientID }
    }

    mutating func resolve(_ ack: SpiritChatAck) -> SpiritChatPendingSend? {
        switch ack {
        case let .delivered(delivery):
            let match = pending.first { $0.clientID == delivery.clientID }
            pending.removeAll { $0.clientID == delivery.clientID }
            return match
        case let .rejected(clientID, code):
            guard let match = pending.first(where: { $0.clientID == clientID }) else { return nil }
            if SpiritChatSendRules.replays(code) {
                return match
            }
            pending.removeAll { $0.clientID == clientID }
            return nil
        }
    }
}
