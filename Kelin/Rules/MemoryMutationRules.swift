import Foundation

enum MemoryMutationRules {
    static let summaryClosedRange = 1...500
    static let clearConfirm = "CLEAR_ALL_MEMORIES"

    static func clearAllConfirmMessage() -> String {
        String(localized: "偏好、知识、情绪和关系都会消失。阶段外形还在。")
    }

    static func validateSummary(_ raw: String) throws -> String {
        let summary = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard summaryClosedRange.contains(summary.count) else {
            throw AppError.invalidInput(craftFieldKey: nil)
        }
        return summary
    }

    static func isSubmittableSummary(_ raw: String) -> Bool {
        (try? validateSummary(raw)) != nil
    }

    static func trimmedCount(_ raw: String) -> Int {
        raw.trimmingCharacters(in: .whitespacesAndNewlines).count
    }

    static func canClearAll(isOffline: Bool) -> Bool {
        !isOffline
    }

    static func removalFailure(for error: AppError) -> MemoryRemovalFailure {
        switch error {
        case .networkUnavailable, .timedOut, .rateLimited, .idempotencyInProgress:
            .retryable
        default:
            .permanent
        }
    }
}

enum MemoryRemovalAction: String, Codable, Equatable, Sendable {
    case seal
    case delete
}

enum MemoryRemovalFailure: Equatable, Sendable {
    case retryable
    case permanent
}

struct MemoryRemovalPayload: Codable, Equatable, Sendable {
    let memoryID: UUID
    let expectedVersion: Int
    let action: MemoryRemovalAction
    let memory: MemorySummary
}

enum MemoryRemovalPayloadCodec {
    static func encode(_ payload: MemoryRemovalPayload) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(payload)
    }

    static func decode(_ data: Data) throws -> MemoryRemovalPayload {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(MemoryRemovalPayload.self, from: data)
    }
}
