import Foundation

struct RoomSnapshot: Equatable, Sendable, Codable {
    let stageImageKey: String
    let letterKey: String?
    let textStatus: String
    let status: SpiritStatus
}

struct QuotaEntry: Equatable, Sendable, Codable {
    let capability: QuotaKind
    let used: Int
    let limit: Int
    let resetAt: Date
}

struct FeatureFlags: Equatable, Sendable, Codable {
    let remoteSearch: Bool
}

struct MemorySummary: Equatable, Sendable, Identifiable, Codable {
    let id: UUID
    let type: String
    let summary: String
    let status: String
    let createdAt: Date
    let version: Int
    let tags: [String]
    let salience: Int
    let confidence: Double

    init(
        id: UUID,
        type: String,
        summary: String,
        status: String,
        createdAt: Date,
        version: Int = 1,
        tags: [String] = [],
        salience: Int = 0,
        confidence: Double = 0
    ) {
        self.id = id
        self.type = type
        self.summary = summary
        self.status = status
        self.createdAt = createdAt
        self.version = version
        self.tags = tags
        self.salience = salience
        self.confidence = confidence
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        type = try container.decode(String.self, forKey: .type)
        summary = try container.decode(String.self, forKey: .summary)
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "active"
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        version = try container.decodeIfPresent(Int.self, forKey: .version) ?? 1
        tags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
        salience = try container.decodeIfPresent(Int.self, forKey: .salience) ?? 0
        confidence = try container.decodeIfPresent(Double.self, forKey: .confidence) ?? 0
    }
}

struct MemoryTombstone: Equatable, Sendable, Identifiable, Codable {
    let id: UUID
    let deletedAt: Date
}

struct MemoryPage: Equatable, Sendable {
    let items: [MemorySummary]
    let tombstones: [MemoryTombstone]
    let nextCursor: String?
    let hasMore: Bool
    let snapshotAt: Date
}

struct MemoryMutation: Equatable, Sendable {
    let resourceType: String
    let resourceID: UUID
    let resourceStatus: String?
    let patch: SessionPatch
}

struct PostcardSummary: Equatable, Sendable, Identifiable, Codable {
    let id: UUID
    let text: String
    let createdAt: Date
}

struct BootstrapSnapshot: Equatable, Sendable, Codable {
    let schemaVersion: Int
    let snapshotVersion: Int
    let apiVersion: String
    let spirit: Spirit?
    let room: RoomSnapshot?
    let onboarding: OnboardingState
    let latestMemories: [MemorySummary]
    let unreadPostcards: [PostcardSummary]
    let quotas: [QuotaEntry]
    let featureFlags: FeatureFlags
    let serverTime: Date
}

enum QuotaPresentation {
    static func text(for kind: QuotaKind, from quotas: [QuotaEntry]) -> String? {
        guard let entry = quotas.first(where: { $0.capability == kind }) else {
            return nil
        }
        return String(localized: "今日 \(entry.used)/\(entry.limit)")
    }
}
