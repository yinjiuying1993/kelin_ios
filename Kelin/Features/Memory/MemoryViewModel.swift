import Foundation

enum MemoryConfirm: Equatable, Identifiable {
    case correct
    case seal
    case delete
    case clearAll

    var id: String {
        switch self {
        case .correct: "correct"
        case .seal: "seal"
        case .delete: "delete"
        case .clearAll: "clearAll"
        }
    }
}

@MainActor
@Observable
final class MemoryViewModel {
    var filter: MemoryFilter = .all
    var selectedMemoryID: UUID?
    var correctionDraft = ""
    var confirm: MemoryConfirm?

    private(set) var memories: [MemorySummary]
    private(set) var spiritName: String
    private(set) var isOffline: Bool
    private(set) var isLoading = false
    private(set) var isMutating = false
    private(set) var hasMore = false
    private(set) var loadError: AppError?
    private(set) var mutationError: AppError?

    private let memoryService: any MemoryServiceProtocol
    private let localStore: LocalStore?
    private let clientIDs: MemoryClientIDStore?
    private let accountUserID: UUID?
    private let snapshotVersionSource: (any SnapshotVersionReading)?
    private let onPatch: ((SessionPatch) -> Void)?
    private var nextCursor: String?
    private var hiddenIDs: Set<UUID> = []
    private var didRetryInvalidCursor = false
    private var isFlushingRemovals = false

    init(
        memories: [MemorySummary],
        spiritName: String,
        isOffline: Bool,
        memoryService: any MemoryServiceProtocol = MockMemoryService(),
        localStore: LocalStore? = nil,
        clientIDs: MemoryClientIDStore? = nil,
        accountUserID: UUID? = nil,
        snapshotVersionSource: (any SnapshotVersionReading)? = nil,
        onPatch: ((SessionPatch) -> Void)? = nil
    ) {
        self.memories = memories
        self.spiritName = spiritName
        self.isOffline = isOffline
        self.memoryService = memoryService
        self.localStore = localStore
        self.clientIDs = clientIDs
        self.accountUserID = accountUserID
        self.snapshotVersionSource = snapshotVersionSource
        self.onPatch = onPatch
    }

    var snapshotVersion: Int {
        snapshotVersionSource?.snapshotVersion ?? 0
    }

    var groups: [MemoryDayGroup] {
        MemoryPresentationRules.groups(
            from: memories,
            filter: .all,
            now: Date(),
            calendar: .current
        )
    }

    var isEmpty: Bool {
        filter == .all
            && memories.isEmpty
            && loadError == nil
            && !isLoading
    }

    var hasNoFilterMatches: Bool {
        filter != .all
            && memories.isEmpty
            && loadError == nil
            && !isLoading
    }

    var selectedItem: MemoryTimelineItem? {
        guard let selectedMemoryID,
              let memory = memories.first(where: { $0.id == selectedMemoryID })
        else {
            return nil
        }
        return MemoryPresentationRules.timelineItem(from: memory)
    }

    var canClearAll: Bool {
        MemoryMutationRules.canClearAll(isOffline: isOffline) && !memories.isEmpty && !isMutating
    }

    func select(_ id: UUID) {
        selectedMemoryID = id
        if let memory = memories.first(where: { $0.id == id }) {
            correctionDraft = memory.summary
        }
        mutationError = nil
    }

    func dismissDetail() {
        selectedMemoryID = nil
        confirm = nil
        correctionDraft = ""
    }

    func applyClearedMemories() {
        hiddenIDs.formUnion(memories.map(\.id))
        memories = []
        nextCursor = nil
        hasMore = false
    }

    func applySnapshotUpdate(
        memories: [MemorySummary]? = nil,
        spiritName: String,
        isOffline: Bool
    ) {
        if let memories {
            let incoming = filter == .all
                ? memories
                : memories.filter { $0.type == filter.rawValue }
            self.memories = MemoryCacheRules.merge(
                existing: self.memories,
                incoming: incoming,
                tombstones: [],
                previouslyHidden: hiddenIDs
            )
        }
        self.spiritName = spiritName
        self.isOffline = isOffline
    }

    func setFilter(_ filter: MemoryFilter) async {
        guard self.filter != filter else { return }
        self.filter = filter
        nextCursor = nil
        hasMore = false
        didRetryInvalidCursor = false
        await load(reset: true)
    }

    func loadInitial() async {
        await loadCachedPreview()
        await load(reset: true)
    }

    func loadMore() async {
        guard hasMore, nextCursor != nil, !isLoading else { return }
        await load(reset: false)
    }

    func refresh() async {
        didRetryInvalidCursor = false
        await load(reset: true)
    }

    func submitCorrect() async {
        guard let memory = selectedMemory else { return }
        do {
            let summary = try MemoryMutationRules.validateSummary(correctionDraft)
            try await runMutation(key: MemoryClientIDStore.correctKey(memory.id)) { clientID in
                try await memoryService.correct(
                    id: memory.id,
                    expectedVersion: memory.version,
                    summary: summary,
                    clientID: clientID
                )
            }
            confirm = nil
        } catch let error as AppError {
            mutationError = error
        } catch {
            mutationError = .unknown(requestID: "")
        }
    }

    func submitSeal() async {
        await submitRemoval(.seal)
    }

    func submitDelete() async {
        await submitRemoval(.delete)
    }

    func flushQueuedRemovals() async {
        guard !isOffline, !isFlushingRemovals, let localStore, let accountUserID else { return }
        isFlushingRemovals = true
        defer { isFlushingRemovals = false }

        let pending: [PendingOperationRecord]
        do {
            pending = try await localStore.fetchPendingOperations(accountUserID: accountUserID)
        } catch {
            return
        }

        for operation in pending where operation.kind == .memorySeal || operation.kind == .memoryDelete {
            if operation.lastErrorCode?.hasPrefix("PERMANENT:") == true {
                continue
            }
            guard let payload = try? MemoryRemovalPayloadCodec.decode(operation.payloadData) else {
                continue
            }
            if let memory = memories.first(where: { $0.id == payload.memoryID }) {
                await hideRemoval(memory)
            } else {
                hiddenIDs.insert(payload.memoryID)
            }
            do {
                let mutation = try await performRemoval(payload, clientID: operation.clientID)
                await finishRemoval(mutation, key: removalKey(payload.action, memoryID: payload.memoryID), clientID: operation.clientID)
            } catch let error as AppError {
                await handleRemovalFailure(error, payload: payload, clientID: operation.clientID)
            } catch {
                await handleRemovalFailure(.unknown(requestID: ""), payload: payload, clientID: operation.clientID)
            }
        }
    }

    func submitClearAll() async {
        guard canClearAll else {
            mutationError = .networkUnavailable
            return
        }
        await submitSimpleMutation(key: MemoryClientIDStore.clearKey) { clientID in
            try await memoryService.clearAll(clientID: clientID)
        }
    }

    private func submitRemoval(_ action: MemoryRemovalAction) async {
        guard let memory = selectedMemory else { return }
        let key = removalKey(action, memoryID: memory.id)
        let clientID = await removalClientID(for: key)
        let payload = MemoryRemovalPayload(
            memoryID: memory.id,
            expectedVersion: memory.version,
            action: action,
            memory: memory
        )

        if isOffline {
            guard await enqueueRemoval(payload, clientID: clientID) else {
                mutationError = .networkUnavailable
                return
            }
            await hideRemoval(memory)
            confirm = nil
            dismissDetail()
            mutationError = nil
            return
        }

        _ = await enqueueRemoval(payload, clientID: clientID)
        await hideRemoval(memory)
        confirm = nil
        dismissDetail()

        do {
            let mutation = try await performRemoval(payload, clientID: clientID)
            await finishRemoval(mutation, key: key, clientID: clientID)
        } catch let error as AppError {
            await handleRemovalFailure(error, payload: payload, clientID: clientID)
        } catch {
            await handleRemovalFailure(.unknown(requestID: ""), payload: payload, clientID: clientID)
        }
    }

    private func removalClientID(for key: String) async -> UUID {
        if let clientIDs, let accountUserID, let clientID = try? await clientIDs.clientID(for: key, accountUserID: accountUserID) {
            return clientID
        }
        return UUID()
    }

    private func removalKey(_ action: MemoryRemovalAction, memoryID: UUID) -> String {
        switch action {
        case .seal:
            MemoryClientIDStore.sealKey(memoryID)
        case .delete:
            MemoryClientIDStore.deleteKey(memoryID)
        }
    }

    private func performRemoval(_ payload: MemoryRemovalPayload, clientID: UUID) async throws -> MemoryMutation {
        switch payload.action {
        case .seal:
            try await memoryService.seal(
                id: payload.memoryID,
                expectedVersion: payload.expectedVersion,
                clientID: clientID
            )
        case .delete:
            try await memoryService.delete(
                id: payload.memoryID,
                expectedVersion: payload.expectedVersion,
                clientID: clientID
            )
        }
    }

    private func finishRemoval(_ mutation: MemoryMutation, key: String, clientID: UUID) async {
        for memory in mutation.patch.memoriesUpsert where MemoryPresentationRules.isListable(memory) {
            hiddenIDs.remove(memory.id)
        }
        hiddenIDs.formUnion(mutation.patch.memoryTombstones.map(\.id))
        memories = MemoryCacheRules.merge(
            existing: memories,
            incoming: mutation.patch.memoriesUpsert,
            tombstones: mutation.patch.memoryTombstones,
            previouslyHidden: hiddenIDs
        )
        onPatch?(mutation.patch)
        await persist(mutation: mutation)
        if let localStore, let accountUserID {
            try? await localStore.deletePendingOperation(id: clientID, accountUserID: accountUserID)
        }
        if let clientIDs, let accountUserID {
            try? await clientIDs.forget(key: key, accountUserID: accountUserID)
        }
        mutationError = nil
    }

    private func handleRemovalFailure(
        _ error: AppError,
        payload: MemoryRemovalPayload,
        clientID: UUID
    ) async {
        if MemoryMutationRules.removalFailure(for: error) == .retryable,
           await enqueueRemoval(payload, clientID: clientID) {
            mutationError = nil
            return
        }

        await restoreRemoval(payload.memory)
        if let localStore, let accountUserID {
            let failed = PendingOperationRecord(
                id: clientID,
                accountUserID: accountUserID,
                kind: payload.action == .seal ? .memorySeal : .memoryDelete,
                clientID: clientID,
                payloadData: (try? MemoryRemovalPayloadCodec.encode(payload)) ?? Data(),
                createdAt: Date(),
                attemptCount: 1,
                nextRetryAt: nil,
                lastErrorCode: "PERMANENT:\(error.diagnosticCode)",
                state: .failed
            )
            try? await localStore.upsertPendingOperation(failed)
        }
        if let clientIDs, let accountUserID {
            try? await clientIDs.forget(key: removalKey(payload.action, memoryID: payload.memoryID), accountUserID: accountUserID)
        }
        mutationError = error
    }

    private func hideRemoval(_ memory: MemorySummary) async {
        let deletedAt = Date()
        hiddenIDs.insert(memory.id)
        memories.removeAll { $0.id == memory.id }
        guard let localStore, let accountUserID else {
            onPatch?(removalTombstonePatch(memory.id, deletedAt: deletedAt))
            return
        }
        let payload = (try? MemoryCodec.encode(memory)) ?? Data()
        try? await localStore.upsertMemory(
            CachedMemoryRecord(
                id: memory.id,
                accountUserID: accountUserID,
                payloadData: payload,
                isTombstone: true,
                updatedAt: deletedAt
            )
        )
        onPatch?(removalTombstonePatch(memory.id, deletedAt: deletedAt))
    }

    private func removalTombstonePatch(_ id: UUID, deletedAt: Date) -> SessionPatch {
        SessionPatch(
            snapshotVersion: snapshotVersion,
            spirit: nil,
            preferences: nil,
            room: nil,
            onboarding: nil,
            memoryTombstones: [MemoryTombstone(id: id, deletedAt: deletedAt)],
            serverTime: nil
        )
    }

    private func restoreRemoval(_ memory: MemorySummary) async {
        hiddenIDs.remove(memory.id)
        memories = MemoryCacheRules.merge(
            existing: memories,
            incoming: [memory],
            tombstones: [],
            previouslyHidden: hiddenIDs
        )
        if let localStore, let accountUserID {
            let payload = (try? MemoryCodec.encode(memory)) ?? Data()
            try? await localStore.upsertMemory(
                CachedMemoryRecord(
                    id: memory.id,
                    accountUserID: accountUserID,
                    payloadData: payload,
                    isTombstone: false,
                    updatedAt: Date()
                )
            )
        }
        onPatch?(
            SessionPatch(
                snapshotVersion: snapshotVersion,
                spirit: nil,
                preferences: nil,
                room: nil,
                onboarding: nil,
                memoriesUpsert: [memory],
                serverTime: nil
            )
        )
    }

    private func enqueueRemoval(_ payload: MemoryRemovalPayload, clientID: UUID) async -> Bool {
        guard let localStore, let accountUserID else { return false }
        do {
            let record = PendingOperationRecord(
                id: clientID,
                accountUserID: accountUserID,
                kind: payload.action == .seal ? .memorySeal : .memoryDelete,
                clientID: clientID,
                payloadData: try MemoryRemovalPayloadCodec.encode(payload),
                createdAt: Date(),
                attemptCount: 0,
                nextRetryAt: nil,
                lastErrorCode: nil,
                state: .pending
            )
            try await localStore.upsertPendingOperation(record)
            return true
        } catch {
            return false
        }
    }

    private var selectedMemory: MemorySummary? {
        guard let selectedMemoryID else { return nil }
        return memories.first(where: { $0.id == selectedMemoryID })
    }

    private func submitSimpleMutation(
        key: String,
        work: (UUID) async throws -> MemoryMutation
    ) async {
        do {
            try await runMutation(key: key, work: work)
            confirm = nil
            if key == MemoryClientIDStore.clearKey || key.hasPrefix("seal:") || key.hasPrefix("delete:") {
                dismissDetail()
            }
        } catch let error as AppError {
            mutationError = error
        } catch {
            mutationError = .unknown(requestID: "")
        }
    }

    private func runMutation(
        key: String,
        work: (UUID) async throws -> MemoryMutation
    ) async throws {
        guard !isOffline || key != MemoryClientIDStore.clearKey else {
            throw AppError.networkUnavailable
        }

        isMutating = true
        defer { isMutating = false }

        let clientID: UUID
        if let clientIDs, let accountUserID {
            clientID = try await clientIDs.clientID(for: key, accountUserID: accountUserID)
        } else {
            clientID = UUID()
        }

        let mutation = try await work(clientID)
        if mutation.patch.clearsAllMemories || mutation.resourceType == "memory_clear" {
            hiddenIDs.formUnion(memories.map(\.id))
        }
        hiddenIDs.formUnion(mutation.patch.memoryTombstones.map(\.id))
        memories = MemoryCacheRules.merge(
            existing: memories,
            incoming: mutation.patch.memoriesUpsert,
            tombstones: mutation.patch.memoryTombstones,
            previouslyHidden: hiddenIDs
        )
        if mutation.patch.clearsAllMemories || mutation.resourceType == "memory_clear" {
            memories = []
        }
        onPatch?(mutation.patch)
        await persist(mutation: mutation)
        if let clientIDs, let accountUserID {
            try? await clientIDs.forget(key: key, accountUserID: accountUserID)
        }
        mutationError = nil
    }

    private func load(reset: Bool) async {
        if isOffline {
            await loadCachedPreview()
            return
        }

        await flushQueuedRemovals()

        isLoading = true
        defer { isLoading = false }

        do {
            let page = try await memoryService.list(
                filter: filter,
                cursor: reset ? nil : nextCursor,
                limit: 30
            )
            let hidden = hiddenIDs.union(page.tombstones.map(\.id))
            memories = MemoryCacheRules.merge(
                existing: reset ? [] : memories,
                incoming: page.items,
                tombstones: page.tombstones,
                previouslyHidden: hidden
            )
            hiddenIDs = hidden
            nextCursor = page.nextCursor
            hasMore = page.hasMore && page.nextCursor?.isEmpty == false
            loadError = nil
            await persist(page: page, replace: reset)
        } catch AppError.invalidCursor {
            nextCursor = nil
            hasMore = false
            if !didRetryInvalidCursor {
                didRetryInvalidCursor = true
                await load(reset: true)
            } else {
                loadError = .invalidCursor
            }
        } catch let error as AppError {
            loadError = error
            if reset {
                await loadCachedPreview()
            }
        } catch {
            loadError = .unknown(requestID: "")
        }
    }

    private func loadCachedPreview() async {
        guard let localStore, let accountUserID else { return }
        do {
            let records = try await localStore.fetchActiveMemories(accountUserID: accountUserID)
            let tombstoned = try await localStore.fetchTombstonedMemories(accountUserID: accountUserID)
            let hidden = Set(tombstoned.map(\.id))
            let cached = records.compactMap { try? MemoryCodec.decode($0.payloadData) }
            memories = MemoryCacheRules.rejectResurrection(cached, hiddenIDs: hidden)
                .filter { MemoryPresentationRules.matches($0, filter: filter) }
        } catch {
            return
        }
    }

    private func persist(page: MemoryPage, replace: Bool) async {
        guard let localStore, let accountUserID else { return }
        do {
            if replace, page.tombstones.isEmpty, page.items.isEmpty, filter == .all {
                try await localStore.clearMemories(accountUserID: accountUserID)
            }
            for item in page.items {
                try await localStore.upsertMemory(
                    CachedMemoryRecord(
                        id: item.id,
                        accountUserID: accountUserID,
                        payloadData: MemoryCodec.encode(item),
                        isTombstone: false,
                        updatedAt: item.createdAt
                    )
                )
            }
            for tombstone in page.tombstones {
                try await localStore.tombstoneMemory(
                    id: tombstone.id,
                    accountUserID: accountUserID,
                    updatedAt: tombstone.deletedAt
                )
            }
        } catch {
            return
        }
    }

    private func persist(mutation: MemoryMutation) async {
        guard let localStore, let accountUserID else { return }
        do {
            if mutation.patch.clearsAllMemories || mutation.resourceType == "memory_clear" {
                try await localStore.clearMemories(accountUserID: accountUserID)
                return
            }
            for item in mutation.patch.memoriesUpsert {
                try await localStore.upsertMemory(
                    CachedMemoryRecord(
                        id: item.id,
                        accountUserID: accountUserID,
                        payloadData: try MemoryCodec.encode(item),
                        isTombstone: !MemoryPresentationRules.isListable(item),
                        updatedAt: Date()
                    )
                )
            }
            for tombstone in mutation.patch.memoryTombstones {
                if let existing = try await localStore.fetchActiveMemories(accountUserID: accountUserID)
                    .first(where: { $0.id == tombstone.id }) {
                    try await localStore.upsertMemory(
                        CachedMemoryRecord(
                            id: existing.id,
                            accountUserID: accountUserID,
                            payloadData: Data(),
                            isTombstone: true,
                            updatedAt: tombstone.deletedAt
                        )
                    )
                } else {
                    try await localStore.tombstoneMemory(
                        id: tombstone.id,
                        accountUserID: accountUserID,
                        updatedAt: tombstone.deletedAt
                    )
                }
            }
        } catch {
            return
        }
    }
}
