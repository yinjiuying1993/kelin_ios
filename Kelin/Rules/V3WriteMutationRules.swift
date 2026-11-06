import Foundation

enum V3WriteMutationRules {
    /// 409 `IDEMPOTENCY_IN_PROGRESS` 且 `retryable=true` 时，用同一 `client_id` 重试。
    static func shouldRetryWithSameClientID(error: AppError, payload: APIErrorPayload) -> Bool {
        error == .idempotencyInProgress && payload.retryable
    }

    static func isRetryableWithoutNewClientID(_ error: AppError) -> Bool {
        switch error {
        case .networkUnavailable, .timedOut, .rateLimited, .idempotencyInProgress:
            true
        default:
            false
        }
    }
}
