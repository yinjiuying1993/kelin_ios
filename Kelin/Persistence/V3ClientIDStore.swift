import Foundation

struct V3StableIDs: Codable, Equatable, Sendable {
    var clientIDsByKey: [String: UUID]
}

enum V3StableIDsCodec {
    static func encode(_ ids: V3StableIDs) throws -> Data {
        try JSONEncoder().encode(ids)
    }

    static func decode(_ data: Data) throws -> V3StableIDs {
        try JSONDecoder().decode(V3StableIDs.self, from: data)
    }
}

enum V3StableIDsDraftID {
    static func make(accountUserID: UUID) -> UUID {
        var bytes = accountUserID.uuid
        bytes.0 = bytes.0 &+ 7
        bytes.1 = ~bytes.1
        bytes.6 = (bytes.6 & 0x0F) | 0x60
        bytes.8 = (bytes.8 & 0x3F) | 0x80
        return UUID(uuid: bytes)
    }
}

/// 传艺 / 问艺写操作的稳定 `client_id`，按动作键持久化以便失败重放。
struct V3ClientIDStore: Sendable {
    private let localStore: LocalStore

    init(localStore: LocalStore) {
        self.localStore = localStore
    }

    func clientID(for key: String, accountUserID: UUID) async throws -> UUID {
        var stored = try await load(accountUserID: accountUserID) ?? V3StableIDs(clientIDsByKey: [:])
        if let existing = stored.clientIDsByKey[key] {
            return existing
        }

        let created = UUID()
        stored.clientIDsByKey[key] = created
        try await persist(stored, accountUserID: accountUserID)
        return created
    }

    func forget(key: String, accountUserID: UUID) async throws {
        var stored = try await load(accountUserID: accountUserID) ?? V3StableIDs(clientIDsByKey: [:])
        stored.clientIDsByKey.removeValue(forKey: key)
        try await persist(stored, accountUserID: accountUserID)
    }

    static let craftCreateKey = "craft:skills:create"

    static func craftPatchKey(_ craftID: UUID) -> String {
        "craft:skills:patch:\(craftID.uuidString.lowercased())"
    }

    static func craftVisibilityKey(_ craftID: UUID) -> String {
        "craft:skills:visibility:\(craftID.uuidString.lowercased())"
    }

    static func craftDeleteKey(_ craftID: UUID) -> String {
        "craft:skills:delete:\(craftID.uuidString.lowercased())"
    }

    static let askMatchKey = "ask:questions:match"

    static func askTurnKey(_ questionID: UUID) -> String {
        "ask:questions:turn:\(questionID.uuidString.lowercased())"
    }

    static func askRatingKey(_ questionID: UUID) -> String {
        "ask:questions:rating:\(questionID.uuidString.lowercased())"
    }

    private func persist(_ ids: V3StableIDs, accountUserID: UUID) async throws {
        let existing = try await loadDraft(accountUserID: accountUserID)
        let record = DraftRecord(
            id: existing?.id ?? V3StableIDsDraftID.make(accountUserID: accountUserID),
            accountUserID: accountUserID,
            kind: .v3StableIDs,
            payloadData: try V3StableIDsCodec.encode(ids),
            updatedAt: Date()
        )
        try await localStore.upsertDraft(record)
    }

    private func load(accountUserID: UUID) async throws -> V3StableIDs? {
        guard let draft = try await loadDraft(accountUserID: accountUserID) else {
            return nil
        }
        return try V3StableIDsCodec.decode(draft.payloadData)
    }

    private func loadDraft(accountUserID: UUID) async throws -> DraftRecord? {
        let drafts = try await localStore.fetchDrafts(accountUserID: accountUserID)
        return drafts.first(where: { $0.kind == .v3StableIDs })
    }
}
