import Foundation

@MainActor
@Observable
final class CraftSkillDetailViewModel {
    private(set) var content: CraftSkillDetailContent?
    var title = ""
    var keywords: [String] = []
    var teachingNotes = ""
    var referenceLinksText = ""
    var isPublic = true

    private(set) var isLoading = false
    private(set) var isMutating = false
    private(set) var loadError: AppError?
    private(set) var mutationError: AppError?
    private(set) var highlightedField: TeachSkillField?
    private(set) var saveAcknowledged = false

    private let craftID: UUID?
    private let craftService: any CraftServiceProtocol
    private let clientIDs: V3ClientIDStore
    private let accountUserID: () -> UUID?
    private let usesRemoteAPI: Bool
    private var isOffline: Bool

    init(
        craftID: UUID?,
        prefetched: CraftSkillDetailContent?,
        craftService: any CraftServiceProtocol,
        clientIDs: V3ClientIDStore,
        accountUserID: @escaping () -> UUID?,
        usesRemoteAPI: Bool,
        isOffline: Bool
    ) {
        self.craftID = craftID
        self.craftService = craftService
        self.clientIDs = clientIDs
        self.accountUserID = accountUserID
        self.usesRemoteAPI = usesRemoteAPI
        self.isOffline = isOffline
        if let prefetched {
            apply(prefetched)
        }
    }

    var mutationErrorMessage: String? {
        mutationError.map { ErrorCopy.app($0).message }
    }

    var canMutate: Bool {
        !isOffline && !isMutating
    }

    func applyEnvironment(isOffline: Bool) {
        self.isOffline = isOffline
    }

    func loadIfNeeded() async {
        guard usesRemoteAPI, let craftID else { return }
        isLoading = content == nil
        defer { isLoading = false }
        do {
            let fetched = try await craftService.fetchSkill(craftID: craftID)
            apply(fetched)
            loadError = nil
        } catch let error as AppError {
            loadError = error
            if content == nil {
                mutationError = error
            }
        } catch {
            loadError = .unknown(requestID: "")
        }
    }

    func save() async {
        guard canMutate else {
            mutationError = isOffline ? .networkUnavailable : nil
            return
        }
        mutationError = nil
        highlightedField = nil
        isMutating = true
        defer { isMutating = false }

        do {
            let updated: CraftSkillDetailContent
            if usesRemoteAPI, let craftID, let accountUserID = accountUserID() {
                let payload = try makeWritePayload()
                let clientID = try await clientIDs.clientID(
                    for: V3ClientIDStore.craftPatchKey(craftID),
                    accountUserID: accountUserID
                )
                updated = try await V3ClientMutationRetry.perform {
                    try await craftService.updateSkill(
                        craftID: craftID,
                        clientID: clientID,
                        title: payload.title,
                        keywords: payload.keywords,
                        description: payload.description,
                        referenceLinks: payload.referenceLinks
                    )
                }
                try? await clientIDs.forget(
                    key: V3ClientIDStore.craftPatchKey(craftID),
                    accountUserID: accountUserID
                )
            } else if let craftID {
                let payload = try makeWritePayload()
                updated = try await craftService.updateSkill(
                    craftID: craftID,
                    clientID: UUID(),
                    title: payload.title,
                    keywords: payload.keywords,
                    description: payload.description,
                    referenceLinks: payload.referenceLinks
                )
            } else {
                throw AppError.notFound
            }
            apply(updated)
            saveAcknowledged = true
            try? await Task.sleep(for: .milliseconds(900))
            saveAcknowledged = false
        } catch let error as AppError {
            mutationError = error
            highlightedField = TeachSkillFormHighlight.focusField(for: error)
        } catch {
            mutationError = .unknown(requestID: "")
        }
    }

    func toggleVisibility() async {
        guard canMutate else {
            mutationError = isOffline ? .networkUnavailable : nil
            return
        }
        let target = !isPublic
        mutationError = nil
        isMutating = true
        defer { isMutating = false }

        do {
            let updated: CraftSkillDetailContent
            if usesRemoteAPI, let craftID, let accountUserID = accountUserID() {
                let clientID = try await clientIDs.clientID(
                    for: V3ClientIDStore.craftVisibilityKey(craftID),
                    accountUserID: accountUserID
                )
                updated = try await V3ClientMutationRetry.perform {
                    try await craftService.setSkillVisibility(
                        craftID: craftID,
                        clientID: clientID,
                        isPublic: target
                    )
                }
                try? await clientIDs.forget(
                    key: V3ClientIDStore.craftVisibilityKey(craftID),
                    accountUserID: accountUserID
                )
            } else if let craftID {
                updated = try await craftService.setSkillVisibility(
                    craftID: craftID,
                    clientID: UUID(),
                    isPublic: target
                )
            } else {
                isPublic = target
                if var current = content {
                    let skill = CraftSkill(
                        id: current.skill.id,
                        title: current.skill.title,
                        isPublic: target,
                        rankTitle: current.skill.rankTitle,
                        points: current.skill.points,
                        lastTaught: current.skill.lastTaught,
                        pointsToNextRank: current.skill.pointsToNextRank
                    )
                    current = CraftSkillDetailContent(
                        skill: skill,
                        skillCode: current.skillCode,
                        resonanceQuote: current.resonanceQuote,
                        nextRankTitle: current.nextRankTitle,
                        previousRankLabel: current.previousRankLabel,
                        keywords: keywords,
                        teachingNotes: teachingNotes,
                        referenceURL: current.referenceURL,
                        referencePath: current.referencePath,
                        referenceSubtitle: current.referenceSubtitle
                    )
                    apply(current)
                }
                return
            }
            apply(updated)
        } catch let error as AppError {
            mutationError = error
        } catch {
            mutationError = .unknown(requestID: "")
        }
    }

    func delete(onDeleted: () -> Void) async {
        guard canMutate else {
            mutationError = isOffline ? .networkUnavailable : nil
            return
        }
        mutationError = nil
        isMutating = true
        defer { isMutating = false }

        do {
            if usesRemoteAPI, let craftID, let accountUserID = accountUserID() {
                let clientID = try await clientIDs.clientID(
                    for: V3ClientIDStore.craftDeleteKey(craftID),
                    accountUserID: accountUserID
                )
                try await V3ClientMutationRetry.perform {
                    try await craftService.deleteSkill(craftID: craftID, clientID: clientID)
                }
                try? await clientIDs.forget(
                    key: V3ClientIDStore.craftDeleteKey(craftID),
                    accountUserID: accountUserID
                )
            } else if let craftID {
                try await craftService.deleteSkill(craftID: craftID, clientID: UUID())
            }
            onDeleted()
        } catch let error as AppError {
            mutationError = error
        } catch {
            mutationError = .unknown(requestID: "")
        }
    }

    func selfTestContext(spiritName: String) -> CraftSelfTestContext? {
        guard let content else { return nil }
        return CraftSelfTestContext(
            craftID: craftID ?? CraftPresentationRules.parseCraftID(content.skill.id),
            skillTitle: title.isEmpty ? content.skill.title : title,
            keywords: keywords,
            teachingNotes: teachingNotes,
            isPublic: isPublic,
            spiritName: spiritName,
            usesRemoteSelfTest: usesRemoteAPI,
            includesSampleThread: !usesRemoteAPI && content.skill.id == "rain-light"
        )
    }

    private func apply(_ detail: CraftSkillDetailContent) {
        content = detail
        title = detail.skill.title
        keywords = detail.keywords
        teachingNotes = detail.teachingNotes
        isPublic = detail.skill.isPublic
        referenceLinksText = detail.referenceURL ?? ""
    }

    private func makeWritePayload() throws -> TeachSkillWriteRules.NormalizedWritePayload {
        try TeachSkillWriteRules.normalizedPayload(
            from: TeachSkillDraft(
                title: title,
                keywords: keywords.joined(separator: "\n"),
                detail: teachingNotes,
                referenceLinks: referenceLinksText
            )
        )
    }
}
