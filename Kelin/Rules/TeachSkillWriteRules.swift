import Foundation

enum TeachSkillWriteRules {
    static func parsedKeywords(from raw: String) -> [String] {
        raw
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    static func parsedReferenceLinks(from raw: String) -> [String] {
        raw
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    struct NormalizedWritePayload: Equatable, Sendable {
        let title: String
        let keywords: [String]
        let description: String
        let referenceLinks: [String]
    }

    static func normalizedPayload(from draft: TeachSkillDraft) throws -> NormalizedWritePayload {
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let description = draft.detail.trimmingCharacters(in: .whitespacesAndNewlines)
        let keywords = parsedKeywords(from: draft.keywords)
        let referenceLinks = parsedReferenceLinks(from: draft.referenceLinks)

        guard !title.isEmpty else {
            throw AppError.invalidInput(craftFieldKey: "title")
        }
        guard !description.isEmpty else {
            throw AppError.invalidInput(craftFieldKey: "detail")
        }
        guard !keywords.isEmpty else {
            throw AppError.invalidInput(craftFieldKey: "keywords")
        }

        return NormalizedWritePayload(
            title: title,
            keywords: keywords,
            description: description,
            referenceLinks: referenceLinks
        )
    }

    static func requestDTO(clientID: UUID, payload: NormalizedWritePayload) -> CraftSkillWriteRequestDTO {
        CraftSkillWriteRequestDTO(
            clientID: clientID,
            title: payload.title,
            keywords: payload.keywords,
            description: payload.description,
            referenceLinks: payload.referenceLinks
        )
    }
}
