import Foundation

enum APIErrorMapper {
    static func map(_ payload: APIErrorPayload, requestID: String) -> AppError {
        switch payload.code {
        case "UNAUTHENTICATED":
            return .unauthenticated
        case "INVALID_INPUT", "DOMAIN_INVALID":
            return .invalidInput(craftFieldKey: payload.details?["field"])
        case "ASK_CLOSED":
            return .askClosed
        case "INVALID_CURSOR":
            return .invalidCursor
        case "NOT_FOUND":
            return .notFound
        case "IDEMPOTENCY_IN_PROGRESS":
            return .idempotencyInProgress
        case "SELF_FRIEND_NOT_ALLOWED":
            return .selfFriendNotAllowed
        case "ACCOUNT_DELETE_PENDING":
            return .accountDeletePending
        case "SPIRIT_NOT_LOST":
            return .spiritNotLost
        case "SPIRIT_NOT_AWAY":
            return .spiritNotAway
        case "RECALL_SOURCE_INVALID":
            return .recallSourceInvalid
        case "IDEMPOTENCY_CONFLICT":
            return .idempotencyConflict
        case "CARD_TEXT_REJECTED":
            return .cardTextRejected
        case "CARD_VOICE_REJECTED":
            return .cardVoiceRejected
        case "CARD_IMAGE_REJECTED":
            return .cardImageRejected
        case "VISIT_CARD_CLOSED":
            return .visitCardClosed
        case "NOT_VISIT_HOST":
            return .notFound
        case "CONFLICT", "MEMORY_NOT_ACTIVE",
             "PROMISE_NOT_ACTIVE", "UPLOAD_NOT_READY",
             "ONBOARDING_INCOMPLETE", "ONBOARDING_ALREADY_COMPLETED":
            return .conflict
        case "UPLOAD_EXPIRED":
            return .timedOut
        case "RATE_LIMITED":
            return .rateLimited
        case "QUOTA_EXCEEDED":
            if let quota = payload.details?["quota"], let kind = QuotaKind(rawValue: quota) {
                let resetAt = payload.details?["reset_at"].flatMap(APIDecoding.parseDate)
                return .quotaExceeded(kind, resetAt: resetAt)
            }
            return .unknown(requestID: requestID)
        case "ASR_EMPTY_RESULT":
            return .asrEmptyResult
        case "MODEL_UNAVAILABLE":
            return .modelUnavailable
        case "DEPENDENCY_UNAVAILABLE":
            return .networkUnavailable
        case "PROVIDER_TIMEOUT":
            return .timedOut
        case "MODERATION_REJECTED":
            return .moderationRejected
        case "CHART_FAILED":
            return .chartFailed
        case "CAST_FAILED":
            return .castFailed
        case "DRAW_FAILED":
            return .drawFailed
        default:
            return .unknown(requestID: requestID)
        }
    }
}
