import Foundation

enum V3ClientMutationRetry {
    static func perform<T: Sendable>(
        maxAttempts: Int = 4,
        delayMilliseconds: UInt64 = 450,
        operation: @Sendable () async throws -> T
    ) async throws -> T {
        var lastError: AppError = .unknown(requestID: "")
        for attempt in 1...maxAttempts {
            do {
                return try await operation()
            } catch let error as AppError {
                lastError = error
                if error == .idempotencyInProgress, attempt < maxAttempts {
                    try await Task.sleep(for: .milliseconds(delayMilliseconds))
                    continue
                }
                throw error
            } catch {
                throw AppError.unknown(requestID: "")
            }
        }
        throw lastError
    }
}
