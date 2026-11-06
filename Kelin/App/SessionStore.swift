import Foundation

@MainActor
protocol SnapshotVersionReading: AnyObject {
    var snapshotVersion: Int { get }
}

@MainActor
@Observable
final class SessionStore: SnapshotVersionReading {
    private(set) var snapshot: BootstrapSnapshot?
    private(set) var needsBootstrapRefresh = false
    private(set) var memoryClearCount = 0
    private(set) var unavailableMemoryIDs: Set<UUID> = []

    var snapshotVersion: Int {
        snapshot?.snapshotVersion ?? 0
    }

    func replace(with snapshot: BootstrapSnapshot) {
        self.snapshot = snapshot
        let activeIDs = Set(snapshot.latestMemories.filter(MemoryPresentationRules.isListable).map(\.id))
        unavailableMemoryIDs.subtract(activeIDs)
        needsBootstrapRefresh = false
    }

    func apply(_ patch: SessionPatch) throws {
        guard let current = snapshot else {
            throw SessionStoreError.missingSnapshot
        }

        guard patch.snapshotVersion >= current.snapshotVersion else {
            needsBootstrapRefresh = true
            throw SessionStoreError.stalePatch(
                currentVersion: current.snapshotVersion,
                patchVersion: patch.snapshotVersion
            )
        }

        let previousMemoryIDs = Set(current.latestMemories.map(\.id))
        snapshot = merge(current: current, patch: patch)
        recordUnavailableMemories(in: patch, previousMemoryIDs: previousMemoryIDs)
        if patch.clearsAllMemories {
            memoryClearCount += 1
        }
        needsBootstrapRefresh = false
    }

    private func recordUnavailableMemories(in patch: SessionPatch, previousMemoryIDs: Set<UUID>) {
        if patch.clearsAllMemories {
            unavailableMemoryIDs.formUnion(previousMemoryIDs)
        }
        unavailableMemoryIDs.formUnion(patch.memoryTombstones.map(\.id))
        for memory in patch.memoriesUpsert {
            if MemoryPresentationRules.isListable(memory) {
                unavailableMemoryIDs.remove(memory.id)
            } else {
                unavailableMemoryIDs.insert(memory.id)
            }
        }
    }

    private func mergeQuotas(current: [QuotaEntry], incoming: [QuotaEntry]?) -> [QuotaEntry] {
        incoming ?? current
    }

    private func mergeMemories(
        _ current: [MemorySummary],
        upsert: [MemorySummary],
        tombstones: [MemoryTombstone],
        clearsAll: Bool
    ) -> [MemorySummary] {
        if clearsAll {
            return []
        }

        var byID = Dictionary(uniqueKeysWithValues: current.map { ($0.id, $0) })
        for memory in upsert {
            if memory.status == "deleted" || memory.status == "sealed" {
                byID.removeValue(forKey: memory.id)
            } else {
                byID[memory.id] = memory
            }
        }
        for tombstone in tombstones {
            byID.removeValue(forKey: tombstone.id)
        }
        return byID.values.sorted {
            if $0.createdAt != $1.createdAt {
                return $0.createdAt > $1.createdAt
            }
            return $0.id.uuidString < $1.id.uuidString
        }
    }

    func clear() {
        snapshot = nil
        needsBootstrapRefresh = false
        unavailableMemoryIDs = []
        memoryClearCount = 0
    }

    private func merge(current: BootstrapSnapshot, patch: SessionPatch) -> BootstrapSnapshot {
        var updatedSpirit = current.spirit

        if let spirit = patch.spirit {
            var next = spirit
            if patch.preferences == nil, let existing = current.spirit, existing.id == spirit.id {
                next.preferences = existing.preferences
            }
            updatedSpirit = next
        }

        if let preferences = patch.preferences, var spirit = updatedSpirit {
            spirit.preferences = preferences
            updatedSpirit = spirit
        }

        return BootstrapSnapshot(
            schemaVersion: current.schemaVersion,
            snapshotVersion: patch.snapshotVersion,
            apiVersion: current.apiVersion,
            spirit: updatedSpirit,
            room: roomAfterPatch(current: current.room, patch: patch),
            onboarding: patch.onboarding ?? current.onboarding,
            latestMemories: mergeMemories(
                current.latestMemories,
                upsert: patch.memoriesUpsert,
                tombstones: patch.memoryTombstones,
                clearsAll: patch.clearsAllMemories
            ),
            unreadPostcards: current.unreadPostcards,
            quotas: mergeQuotas(current: current.quotas, incoming: patch.quotas),
            featureFlags: current.featureFlags,
            serverTime: patch.serverTime ?? current.serverTime
        )
    }

    private func roomAfterPatch(current: RoomSnapshot?, patch: SessionPatch) -> RoomSnapshot? {
        patch.room ?? current
    }
}
