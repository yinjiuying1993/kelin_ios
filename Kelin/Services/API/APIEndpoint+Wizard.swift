import Foundation

extension APIEndpoint {
    static let wizardPOSTTimeout: TimeInterval = 120

    static func wizardPeachBlossom(body: Data) -> APIEndpoint {
        post("/wizard/peach-blossom", body: body, timeout: wizardPOSTTimeout)
    }

    static func wizardZiwei(body: Data) -> APIEndpoint {
        post("/wizard/ziwei", body: body, timeout: wizardPOSTTimeout)
    }

    static func wizardDivination(body: Data) -> APIEndpoint {
        post("/wizard/divination", body: body, timeout: wizardPOSTTimeout)
    }

    static func wizardTarot(body: Data) -> APIEndpoint {
        post("/wizard/tarot", body: body, timeout: wizardPOSTTimeout)
    }

    static func wizardReadings(
        kind: WizardReadingKind,
        cursor: String?,
        limit: Int = 30
    ) -> APIEndpoint {
        pagedGet(
            "/wizard/readings",
            cursor: cursor,
            extra: [URLQueryItem(name: "kind", value: kind.rawValue)],
            limit: min(max(limit, 1), 50)
        )
    }

    static func wizardReading(id: UUID) -> APIEndpoint {
        get("/wizard/readings/\(id.uuidString.lowercased())")
    }
}
