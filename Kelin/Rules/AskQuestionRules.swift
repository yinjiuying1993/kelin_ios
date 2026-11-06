import Foundation

enum AskQuestionRules {
    static let textLengthRange = 1...500

    static func normalizedQuestionText(_ raw: String) throws -> String {
        try normalizedText(raw)
    }

    static func normalizedTurnText(_ raw: String) throws -> String {
        try normalizedText(raw)
    }

    private static func normalizedText(_ raw: String) throws -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard textLengthRange.contains(trimmed.count) else {
            throw AppError.invalidInput(craftFieldKey: nil)
        }
        return trimmed
    }
}
