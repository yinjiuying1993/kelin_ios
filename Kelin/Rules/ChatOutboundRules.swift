import Foundation

enum ChatOutboundRules {
    static let maxQueuedCount = 3
    static let maxContentLength = 4_000

    static func canAcceptSubmission(messages: [ChatMessage]) -> Bool {
        queuedUserMessageCount(messages) < maxQueuedCount
    }

    static func queuedUserMessageCount(_ messages: [ChatMessage]) -> Int {
        messages.filter { $0.role == .user && $0.status == .queued }.count
    }

    static func hasInFlight(messages: [ChatMessage]) -> Bool {
        messages.contains { $0.role == .user && $0.status == .sending }
    }

    static func normalizeInterruptedOutbound(_ messages: [ChatMessage]) -> [ChatMessage] {
        messages.map { message in
            guard message.role == .user, message.status == .sending else {
                return message
            }
            return message.with(status: .queued)
        }
    }

    static func nextSendableMessage(in messages: [ChatMessage]) -> ChatMessage? {
        ChatHistoryRules.stableSort(messages).first { message in
            message.role == .user && message.status == .queued
        }
    }

    static func validateContent(_ raw: String) throws -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw AppError.invalidInput(craftFieldKey: nil)
        }
        guard trimmed.count <= maxContentLength else {
            throw AppError.invalidInput(craftFieldKey: nil)
        }
        return trimmed
    }

    static func makeOutboundUserMessage(
        clientMessageID: UUID,
        content: String,
        createdAt: Date,
        status: ChatMessage.Status = .queued,
        source: ChatMessage.Source = .text
    ) -> ChatMessage {
        ChatMessage(
            id: clientMessageID,
            clientID: clientMessageID,
            role: .user,
            content: content,
            source: source,
            status: status,
            createdAt: createdAt
        )
    }

    static func makePendingOperation(
        accountUserID: UUID,
        payload: ChatSendPayload,
        createdAt: Date
    ) throws -> PendingOperationRecord {
        PendingOperationRecord(
            id: payload.messageID,
            accountUserID: accountUserID,
            kind: .chat,
            clientID: payload.clientMessageID,
            payloadData: try ChatSendPayloadCodec.encode(payload),
            createdAt: createdAt,
            attemptCount: 0,
            nextRetryAt: nil,
            lastErrorCode: nil,
            state: .pending
        )
    }
}

enum ChatPresenceRules {
    static func allowsNormalChat(_ status: SpiritStatus) -> Bool {
        status == .home
    }

    static func line(for status: SpiritStatus) -> String? {
        switch status {
        case .study:
            String(localized: "它在学。")
        case .away:
            String(localized: "它去了朋友家。")
        case .home, .lost:
            nil
        }
    }
}

struct ChatSessionOverlay: Equatable, Sendable {
    var address: String?
    var forbiddenAddress: String?
    var doNotRemember: String?
    var correction: String?

    static let empty = ChatSessionOverlay()
}

enum ChatOverlayRules {
    static func applying(_ content: String, to current: ChatSessionOverlay) -> ChatSessionOverlay {
        var next = current
        let text = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if isCorrection(text) {
            next.correction = clip(text)
        }
        if let topic = doNotRememberTopic(in: text) {
            next.doNotRemember = topic
        }
        if let banned = token(after: forbiddenPrefixes, in: text) {
            next.forbiddenAddress = banned
            if next.address == banned {
                next.address = nil
            }
        }
        if let name = token(after: addressPrefixes, in: text, rejectingPrecededBy: addressBlockers),
           name != next.forbiddenAddress {
            next.address = name
        }
        return next
    }

    static func memoryRows(from overlay: ChatSessionOverlay) -> [String] {
        _ = overlay
        return []
    }

    private static let addressPrefixes = ["以后叫我", "叫我", "我叫"]
    private static let forbiddenPrefixes = ["别再叫我", "不要叫我", "不准叫我", "别叫我", "别再叫", "不要叫"]
    private static let addressBlockers = ["别再", "不要", "不准", "别"]
    private static let doNotRememberMarkers = ["不要保存", "忘掉这个", "不要记", "别保存", "别记"]
    private static let correctionMarkers = ["你记错了", "我没说过", "不是叫"]

    private static func isCorrection(_ text: String) -> Bool {
        correctionMarkers.contains { text.contains($0) }
    }

    private static func doNotRememberTopic(in text: String) -> String? {
        let matched = doNotRememberMarkers
            .filter { text.contains($0) }
            .max(by: { $0.count < $1.count })
        guard let matched, let range = text.range(of: matched) else {
            return nil
        }
        if let after = token(after: [matched], in: text) {
            return after
        }
        let before = text[..<range.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
        let topic = String(before.suffix(12))
        return topic.isEmpty ? "这个" : topic
    }

    private static func token(
        after prefixes: [String],
        in text: String,
        rejectingPrecededBy blockers: [String] = []
    ) -> String? {
        let ordered = prefixes.sorted { $0.count > $1.count }
        for prefix in ordered {
            guard let range = text.range(of: prefix) else {
                continue
            }
            let before = text[..<range.lowerBound]
            if blockers.contains(where: { before.hasSuffix($0) }) {
                continue
            }
            var rest = text[range.upperBound...]
            rest = rest.drop(while: { $0 == " " || $0 == "，" || $0 == "," || $0 == "：" || $0 == ":" })
            var token = ""
            for character in rest {
                if "，。！？,.!?、；;：: \n".contains(character) {
                    break
                }
                token.append(character)
                if token.count == 12 {
                    break
                }
            }
            let value = token.trimmingCharacters(in: CharacterSet(charactersIn: "了吧啊呀"))
            if !value.isEmpty {
                return value
            }
        }
        return nil
    }

    private static func clip(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > 80 else {
            return trimmed
        }
        return String(trimmed.prefix(80))
    }
}
