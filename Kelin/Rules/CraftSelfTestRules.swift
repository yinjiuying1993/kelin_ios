import Foundation

struct CraftSelfTestSession: Equatable, Sendable {
    let ticket: UUID
    let expiresAt: Date
}

enum CraftSelfTestRules {
    static let textLengthRange = 1...500

    static func normalizedTurnText(_ raw: String) throws -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard textLengthRange.contains(trimmed.count) else {
            throw AppError.invalidInput(craftFieldKey: nil)
        }
        return trimmed
    }
}
