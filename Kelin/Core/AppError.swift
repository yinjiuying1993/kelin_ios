import Foundation

enum PermissionKind: String, CaseIterable, Equatable, Sendable {
    case microphone
    case photoLibrary
    case location
    case notifications
}

enum QuotaKind: String, CaseIterable, Equatable, Sendable, Codable {
    case chat
    case asr
    case tts
    case search
    case visit
}

enum AppError: Error, Equatable, Sendable {
    case unauthenticated
    case networkUnavailable
    case timedOut
    case invalidInput(craftFieldKey: String?)
    case askClosed
    case invalidCursor
    case permissionDenied(PermissionKind)
    case rateLimited
    case quotaExceeded(QuotaKind, resetAt: Date?)
    case asrEmptyResult
    case modelUnavailable
    case moderationRejected
    case chartFailed
    case castFailed
    case drawFailed
    case notFound
    case conflict
    case selfFriendNotAllowed
    case accountDeletePending
    case spiritNotLost
    case spiritNotAway
    case recallSourceInvalid
    case idempotencyConflict
    case idempotencyInProgress
    case cardTextRejected
    case cardVoiceRejected
    case cardImageRejected
    case visitCardClosed
    case decoding
    case cancelled
    case unknown(requestID: String)

    var diagnosticCode: String {
        switch self {
        case .unauthenticated:
            "UNAUTHENTICATED"
        case .networkUnavailable:
            "NETWORK_UNAVAILABLE"
        case .timedOut:
            "TIMED_OUT"
        case .invalidInput:
            "INVALID_INPUT"
        case .askClosed:
            "ASK_CLOSED"
        case .invalidCursor:
            "INVALID_CURSOR"
        case let .permissionDenied(kind):
            "PERMISSION_DENIED_\(kind.rawValue.uppercased())"
        case .rateLimited:
            "RATE_LIMITED"
        case let .quotaExceeded(kind, _):
            "QUOTA_EXCEEDED_\(kind.rawValue.uppercased())"
        case .asrEmptyResult:
            "ASR_EMPTY_RESULT"
        case .modelUnavailable:
            "MODEL_UNAVAILABLE"
        case .moderationRejected:
            "MODERATION_REJECTED"
        case .chartFailed:
            "CHART_FAILED"
        case .castFailed:
            "CAST_FAILED"
        case .drawFailed:
            "DRAW_FAILED"
        case .notFound:
            "NOT_FOUND"
        case .conflict:
            "CONFLICT"
        case .selfFriendNotAllowed:
            "SELF_FRIEND_NOT_ALLOWED"
        case .accountDeletePending:
            "ACCOUNT_DELETE_PENDING"
        case .spiritNotLost:
            "SPIRIT_NOT_LOST"
        case .spiritNotAway:
            "SPIRIT_NOT_AWAY"
        case .recallSourceInvalid:
            "RECALL_SOURCE_INVALID"
        case .idempotencyConflict:
            "IDEMPOTENCY_CONFLICT"
        case .idempotencyInProgress:
            "IDEMPOTENCY_IN_PROGRESS"
        case .cardTextRejected:
            "CARD_TEXT_REJECTED"
        case .cardVoiceRejected:
            "CARD_VOICE_REJECTED"
        case .cardImageRejected:
            "CARD_IMAGE_REJECTED"
        case .visitCardClosed:
            "VISIT_CARD_CLOSED"
        case .decoding:
            "DECODING"
        case .cancelled:
            "CANCELLED"
        case .unknown:
            "UNKNOWN"
        }
    }

    var diagnosticRequestID: String? {
        if case let .unknown(requestID) = self, !requestID.isEmpty {
            return requestID
        }
        return nil
    }
}
