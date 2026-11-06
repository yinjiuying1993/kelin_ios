import Foundation

@MainActor
@Observable
final class SocialViewModel {
    private(set) var phase: SocialScreenPhase
    private(set) var peers: [SocialPeerFixture]
    private(set) var postcards: [SocialPostcardFixture] = []
    var selectedPostcardID: UUID?
    private(set) var visitEnabled: Bool
    private(set) var copiedInviteCode = false
    private(set) var bannerMessage: String?
    var showsAddFriend = false
    var draftInviteCode = ""
    var pendingUnfriend: SocialPeerFixture?
    var letterNote = ""
    var letterVoiceURL: URL?
    var letterVoiceDuration: TimeInterval = 0
    var letterVoiceCapped = false
    var letterPhotoData: Data?
    var letterVoiceKey: String?
    var letterImageKey: String?
    var letterVoiceTitle = ""
    var letterImageTitle = ""
    var letterImageCaption = ""
    var replyVoiceKey: String?
    var replyImageKey: String?
    var replyTitleText = ""
    var replyCardID: UUID?
    private(set) var inboundVisits: [FootprintVisitCard] = []
    private(set) var outboundVisits: [FootprintVisitCard] = []
    private(set) var visitDetail: VisitCardDetail?
    var showsVisitDetail = false
    var replyNote = ""
    var replyVoiceURL: URL?
    var replyVoiceDuration: TimeInterval = 0
    var replyVoiceCapped = false
    var replyPhotoData: Data?
    private var replyRecipientKey: String?

    let inviteCode: String
    let isOffline: Bool
    let usesRemoteSocialAPI: Bool
    private let socialService: (any SocialServiceProtocol)?
    private let visitCardService: (any VisitCardServiceProtocol)?
    private let fallbackVisitAPIBaseURL: URL?

    private var visitAPIBaseURL: URL? {
        guard let fallbackVisitAPIBaseURL else { return nil }
        return APIServerPreference.baseURL(fallback: fallbackVisitAPIBaseURL)
    }
    private let settingsService: (any SettingsServiceProtocol)?
    private let localStore: LocalStore?
    private let clientIDs: P16P20ClientIDStore?
    private let accountUserID: UUID?
    private let onPatch: ((SessionPatch) -> Void)?
    private let onFriendCount: ((Int) -> Void)?
    private var snapshotVersion: Int
    private var unreadCursor: String?
    private var unreadOnlyFilter = true

    var postcard: SocialPostcardFixture? {
        postcards.first
    }

    var selectedPostcard: SocialPostcardFixture? {
        guard let selectedPostcardID else { return nil }
        return postcards.first { $0.id == selectedPostcardID }
    }

    var visiblePeers: [SocialPeerFixture] {
        switch phase {
        case .noFriends:
            SocialDraftFixtures.npcPeers
        case .friendsEmpty, .unreadPostcard:
            peers
        }
    }

    var friendsSectionNote: String? {
        phase == .noFriends ? SocialPresentationRules.noFriendsCopy() : nil
    }

    var visitsSectionTitle: String {
        phase == .unreadPostcard
            ? SocialDraftFixtures.lastNightTitle
            : SocialDraftFixtures.latestVisitsTitle
    }

    var visitsSectionMeta: String {
        if phase == .unreadPostcard {
            return postcard?.timeLabel ?? SocialDraftFixtures.emptyVisitsLabel
        }
        return SocialDraftFixtures.emptyVisitsLabel
    }

    var visitHint: String {
        visitEnabled
            ? SocialDraftFixtures.allowVisitsSubtitle
            : SocialPresentationRules.visitOffCopy()
    }

    var showsUnfriendConfirm: Bool {
        get { pendingUnfriend != nil }
        set {
            if !newValue {
                pendingUnfriend = nil
            }
        }
    }

    init(
        inviteCode: String,
        isOffline: Bool,
        visitEnabled: Bool,
        usesRemoteSocialAPI: Bool = false,
        phase: SocialScreenPhase = .noFriends,
        socialService: (any SocialServiceProtocol)? = nil,
        visitCardService: (any VisitCardServiceProtocol)? = nil,
        visitAPIBaseURL: URL? = nil,
        settingsService: (any SettingsServiceProtocol)? = nil,
        localStore: LocalStore? = nil,
        clientIDs: P16P20ClientIDStore? = nil,
        accountUserID: UUID? = nil,
        snapshotVersion: Int = 0,
        onPatch: ((SessionPatch) -> Void)? = nil,
        onFriendCount: ((Int) -> Void)? = nil
    ) {
        let remote = usesRemoteSocialAPI && socialService != nil
        let normalizedInvite = SocialPresentationRules.normalizeInviteCode(inviteCode)
        self.inviteCode = normalizedInvite.isEmpty && !remote
            ? SocialPresentationRules.sampleInviteCode
            : normalizedInvite
        self.isOffline = isOffline
        self.usesRemoteSocialAPI = remote
        self.socialService = socialService
        self.visitCardService = visitCardService
        self.fallbackVisitAPIBaseURL = visitAPIBaseURL
        self.settingsService = settingsService
        self.localStore = localStore
        self.clientIDs = clientIDs
        self.accountUserID = accountUserID
        self.snapshotVersion = snapshotVersion
        self.onPatch = onPatch
        self.onFriendCount = onFriendCount
        self.visitEnabled = visitEnabled
        if remote {
            self.phase = .noFriends
            peers = []
            postcards = []
        } else {
            self.phase = phase
            switch phase {
            case .noFriends:
                peers = SocialDraftFixtures.npcPeers
                postcards = []
            case .friendsEmpty:
                peers = SocialDraftFixtures.friendPeers
                postcards = []
            case .unreadPostcard:
                peers = SocialDraftFixtures.friendPeers
                postcards = [SocialDraftFixtures.unreadPostcard]
            }
        }
    }

    func copyInviteCode() {
        copiedInviteCode = true
        bannerMessage = String(localized: "邀请码已复制")
    }

    func setVisitEnabled(_ enabled: Bool) {
        let previous = visitEnabled
        visitEnabled = enabled
        guard usesRemoteSocialAPI, let settingsService else { return }
        Task {
            do {
                let clientID = try await stableClientID(for: P16P20ClientIDStore.settingsVisitKey)
                let patch = try await settingsService.patchSpirit(
                    expectedVersion: snapshotVersion,
                    name: nil,
                    preferences: PreferencesPatchDTO(visitOn: enabled),
                    clientID: clientID
                )
                snapshotVersion = patch.snapshotVersion
                onPatch?(patch)
                try? await forgetClientID(P16P20ClientIDStore.settingsVisitKey)
            } catch {
                visitEnabled = previous
                bannerMessage = ErrorCopy.app(error as? AppError ?? .unknown(requestID: "")).message
            }
        }
    }

    func openPostcard(_ id: UUID) {
        selectedPostcardID = id
        markPostcardRead(id)
    }

    func markPostcardRead(_ id: UUID? = nil) {
        let target = id ?? postcard?.id
        guard let target, let index = postcards.firstIndex(where: { $0.id == target }) else { return }
        let previous = postcards[index]
        postcards[index].isUnread = false
        guard previous.isUnread, usesRemoteSocialAPI, let socialService else { return }
        Task {
            do {
                let clientID = try await stableClientID(for: P16P20ClientIDStore.postcardReadKey(target))
                let mutation = try await socialService.markRead(postcardID: target, clientID: clientID)
                onPatch?(mutation.patch)
                await cache(postcards: mutation.patch.postcardsUpsert)
            } catch {
                if let index = postcards.firstIndex(where: { $0.id == target }) {
                    postcards[index] = previous
                }
                bannerMessage = ErrorCopy.app(error as? AppError ?? .unknown(requestID: "")).message
            }
        }
    }

    func replyToPostcard() {
        bannerMessage = String(localized: "回应先留在这一页，不会替你选去谁家")
    }

    func clearLetterNote() {
        letterNote = ""
    }

    func removeLetterVoice() {
        if let letterVoiceURL {
            try? FileManager.default.removeItem(at: letterVoiceURL)
        }
        letterVoiceURL = nil
        letterVoiceDuration = 0
        letterVoiceCapped = false
        letterVoiceKey = nil
    }

    func removeLetterPhoto() {
        letterPhotoData = nil
        letterImageKey = nil
    }

    func prepareReply(for recipientKey: String) {
        guard replyRecipientKey != recipientKey else { return }
        replyRecipientKey = recipientKey
        replyNote = ""
        removeReplyVoice()
        removeReplyPhoto()
    }

    func clearReplyNote() {
        replyNote = ""
    }

    func removeReplyVoice() {
        if let replyVoiceURL {
            try? FileManager.default.removeItem(at: replyVoiceURL)
        }
        replyVoiceURL = nil
        replyVoiceDuration = 0
        replyVoiceCapped = false
        replyVoiceKey = nil
    }

    func removeReplyPhoto() {
        replyPhotoData = nil
        replyImageKey = nil
    }

    var letterCanSubmit: Bool {
        !trimmed(letterNote).isEmpty || letterVoiceURL != nil || letterVoiceKey != nil || letterPhotoData != nil || letterImageKey != nil
    }

    var replyCanSubmit: Bool {
        !trimmed(replyNote).isEmpty || replyVoiceURL != nil || replyVoiceKey != nil || replyPhotoData != nil || replyImageKey != nil
    }

    func playbackURL(for url: URL) -> URL {
        VisitCardMapper.rewrittenURL(url, apiBaseURL: visitAPIBaseURL) ?? url
    }

    func refreshVisitLanes() async {
        inboxCursor = nil
        outboxCursor = nil
        await loadVisits(.inbox, reset: true)
        await loadVisits(.outbox, reset: true)
    }

    func reloadVisitLane(_ lane: FootprintLane) async {
        let box: VisitCardBox = lane == .inbound ? .inbox : .outbox
        if box == .inbox {
            inboxCursor = nil
        } else {
            outboxCursor = nil
        }
        await loadVisits(box, reset: true)
    }

    func loadPreparedCard() async {
        guard usesRemoteSocialAPI, let visitCardService else { return }
        do {
            let draft = try await visitCardService.loadDraft()
            letterNote = draft.body ?? ""
            letterVoiceKey = draft.voice?.key
            letterVoiceTitle = draft.voice?.title ?? ""
            letterVoiceDuration = TimeInterval(draft.voice?.seconds ?? 0)
            letterImageKey = draft.image?.key
            letterImageTitle = draft.image?.title ?? ""
            letterImageCaption = draft.image?.caption ?? ""
        } catch {
            bannerMessage = visitFailureMessage(error)
        }
    }

    func savePreparedCard(voiceData: Data?, imageJPEG: Data?) async -> Bool {
        guard letterCanSubmit || voiceData != nil || imageJPEG != nil else { return false }
        guard let visitCardService else {
            bannerMessage = String(localized: "还没带上，再试一次")
            return false
        }
        do {
            if let voiceData {
                letterVoiceKey = try await upload(
                    data: voiceData,
                    kind: .voice,
                    mime: "audio/mp4",
                    using: visitCardService
                )
            }
            if let imageJPEG {
                letterImageKey = try await upload(
                    data: imageJPEG,
                    kind: .image,
                    mime: "image/jpeg",
                    using: visitCardService
                )
            }
            let write = VisitCardWrite(
                body: trimmed(letterNote),
                voiceKey: letterVoiceKey,
                voiceSeconds: voiceSeconds(letterVoiceDuration, hasMedia: letterVoiceKey != nil),
                voiceTitle: trimmed(letterVoiceTitle),
                imageKey: letterImageKey,
                imageTitle: trimmed(letterImageTitle),
                imageCaption: trimmed(letterImageCaption)
            )
            guard !write.isEmpty else { return false }
            let clientID = try await stableClientID(for: Self.visitCardSaveKey)
            _ = try await visitCardService.save(write, clientID: clientID)
            try? await forgetClientID(Self.visitCardSaveKey)
            return true
        } catch {
            if (error as? AppError) == .idempotencyConflict {
                try? await forgetClientID(Self.visitCardSaveKey)
            }
            bannerMessage = visitFailureMessage(error)
            return false
        }
    }

    func clearPreparedCard() async {
        letterNote = ""
        letterVoiceTitle = ""
        letterImageTitle = ""
        letterImageCaption = ""
        removeLetterVoice()
        removeLetterPhoto()
        guard usesRemoteSocialAPI, let visitCardService else { return }
        do {
            try? await forgetClientID(Self.visitCardSaveKey)
            let clientID = try await stableClientID(for: Self.visitCardClearKey)
            _ = try await visitCardService.save(VisitCardWrite(), clientID: clientID)
            try? await forgetClientID(Self.visitCardClearKey)
        } catch {
            bannerMessage = visitFailureMessage(error)
        }
    }

    func beginReply(cardID: UUID) async {
        replyCardID = cardID
        guard let visitCardService else { return }
        guard let detail = try? await visitCardService.detail(id: cardID) else { return }
        replyNote = detail.reply?.body ?? ""
        replyTitleText = detail.row.replyTitle ?? ""
        replyVoiceKey = detail.reply?.voice?.key
        replyImageKey = detail.reply?.image?.key
    }

    func saveReply(voiceData: Data?, imageJPEG: Data?) async -> Bool {
        guard let cardID = replyCardID, let visitCardService else {
            bannerMessage = String(localized: "还没带上，再试一次")
            return false
        }
        do {
            if let voiceData {
                replyVoiceKey = try await upload(
                    data: voiceData,
                    kind: .voice,
                    mime: "audio/mp4",
                    using: visitCardService
                )
            }
            if let imageJPEG {
                replyImageKey = try await upload(
                    data: imageJPEG,
                    kind: .image,
                    mime: "image/jpeg",
                    using: visitCardService
                )
            }
            let write = VisitCardWrite(
                body: trimmed(replyNote),
                voiceKey: replyVoiceKey,
                voiceSeconds: voiceSeconds(replyVoiceDuration, hasMedia: replyVoiceKey != nil),
                voiceTitle: nil,
                imageKey: replyImageKey,
                imageTitle: nil,
                imageCaption: nil,
                replyTitle: trimmed(replyTitleText)
            )
            guard !write.isEmpty else { return false }
            let clientID = try await stableClientID(for: Self.visitCardReplyKey(cardID))
            _ = try await visitCardService.reply(cardID: cardID, write: write, clientID: clientID)
            try? await forgetClientID(Self.visitCardReplyKey(cardID))
            await refreshVisitLanes()
            return true
        } catch {
            if (error as? AppError) == .idempotencyConflict {
                try? await forgetClientID(Self.visitCardReplyKey(cardID))
            }
            bannerMessage = visitFailureMessage(error)
            return false
        }
    }

    func loadOutboundReply(id: UUID) async -> Bool {
        guard let visitCardService else { return false }
        guard let current = outboundVisits.first(where: { $0.postcardID == id }) else { return false }
        let alreadyLoaded = current.echoBody?.isEmpty == false || current.replyVoice != nil || current.replyToken != nil
        if current.showsUnread {
            markVisitReadLocally(id)
            do {
                let clientID = try await stableClientID(for: Self.visitCardReadKey(id))
                try await visitCardService.markRead(cardID: id, clientID: clientID)
                try? await forgetClientID(Self.visitCardReadKey(id))
            } catch {
                bannerMessage = visitFailureMessage(error)
                return false
            }
        }
        if alreadyLoaded { return true }
        do {
            let detail = try await visitCardService.detail(id: id)
            guard let index = outboundVisits.firstIndex(where: { $0.postcardID == id }) else { return false }
            outboundVisits[index] = VisitCardMapper.applyingReply(
                detail,
                to: outboundVisits[index],
                apiBaseURL: visitAPIBaseURL
            )
            return true
        } catch {
            bannerMessage = visitFailureMessage(error)
            return false
        }
    }

    func openVisitCard(_ id: UUID) async {
        guard let visitCardService else { return }
        markVisitReadLocally(id)
        do {
            let clientID = try await stableClientID(for: Self.visitCardReadKey(id))
            try await visitCardService.markRead(cardID: id, clientID: clientID)
            try? await forgetClientID(Self.visitCardReadKey(id))
            visitDetail = try await visitCardService.detail(id: id)
            showsVisitDetail = true
        } catch let error as AppError where error == .invalidCursor {
            await refreshVisitLanes()
        } catch {
            bannerMessage = visitFailureMessage(error)
        }
    }

    private var inboxCursor: String?
    private var outboxCursor: String?

    private func loadVisits(_ box: VisitCardBox, reset: Bool) async {
        guard usesRemoteSocialAPI, let visitCardService else { return }
        let cursor = box == .inbox ? inboxCursor : outboxCursor
        do {
            let page = try await visitCardService.list(box: box, cursor: reset ? nil : cursor, limit: 20)
            let cards = page.items.map {
                VisitCardMapper.footprintCard(from: $0, box: box, apiBaseURL: visitAPIBaseURL)
            }
            if box == .inbox {
                inboundVisits = reset ? cards : inboundVisits + cards
                inboxCursor = page.hasMore ? page.nextCursor : nil
            } else {
                outboundVisits = reset ? cards : outboundVisits + cards
                outboxCursor = page.hasMore ? page.nextCursor : nil
            }
        } catch let error as AppError where error == .invalidCursor {
            if box == .inbox { inboxCursor = nil } else { outboxCursor = nil }
            if !reset {
                await loadVisits(box, reset: true)
            }
        } catch {
            bannerMessage = visitFailureMessage(error)
        }
    }

    private func markVisitReadLocally(_ id: UUID) {
        if let index = inboundVisits.firstIndex(where: { $0.postcardID == id }) {
            inboundVisits[index].showsUnread = false
        }
        if let index = outboundVisits.firstIndex(where: { $0.postcardID == id }) {
            outboundVisits[index].showsUnread = false
        }
    }

    private func upload(
        data: Data,
        kind: VisitCardMediaKind,
        mime: String,
        using service: any VisitCardServiceProtocol
    ) async throws -> String {
        guard data.count > 0, data.count <= 5 * 1_024 * 1_024 else {
            throw kind == .voice ? AppError.cardVoiceRejected : AppError.cardImageRejected
        }
        let keyName = Self.visitCardUploadKey(kind.rawValue)
        let clientID = try await stableClientID(for: keyName)
        let ticket = try await service.issueUpload(
            kind: kind,
            mime: mime,
            sizeBytes: data.count,
            clientID: clientID
        )
        guard let base = visitAPIBaseURL else { throw AppError.networkUnavailable }
        do {
            try await service.putUpload(ticket, data: data, mime: mime, apiBaseURL: base)
        } catch {
            throw AppError.networkUnavailable
        }
        try? await forgetClientID(keyName)
        return ticket.objectKey
    }

    private func visitFailureMessage(_ error: Error) -> String {
        let appError = error as? AppError ?? .unknown(requestID: "")
        if appError == .networkUnavailable {
            return String(localized: "还没带上，再试一次")
        }
        return ErrorCopy.app(appError).message
    }

    private func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func voiceSeconds(_ duration: TimeInterval, hasMedia: Bool) -> Int? {
        guard hasMedia else { return nil }
        return min(max(Int(duration.rounded()), 1), 30)
    }

    private static let visitCardSaveKey = "visit-card.save"
    private static let visitCardClearKey = "visit-card.clear"
    private static func visitCardUploadKey(_ kind: String) -> String { "visit-card.upload.\(kind)" }
    private static func visitCardReplyKey(_ id: UUID) -> String { "visit-card.reply.\(id.uuidString.lowercased())" }
    private static func visitCardReadKey(_ id: UUID) -> String { "visit-card.read.\(id.uuidString.lowercased())" }

    func submitFriendCode() {
        do {
            let code = try SocialPresentationRules.validateInviteCode(draftInviteCode, selfCode: inviteCode)
            guard usesRemoteSocialAPI, let socialService else {
                bannerMessage = String(localized: "社交接口尚未开通，邀请码先留在这一页")
                showsAddFriend = false
                draftInviteCode = ""
                return
            }
            Task {
                do {
                    let clientID = try await stableClientID(for: P16P20ClientIDStore.addFriendKey(code))
                    let mutation = try await socialService.addFriend(inviteCode: code, clientID: clientID)
                    onPatch?(mutation.patch)
                    showsAddFriend = false
                    draftInviteCode = ""
                    await refreshRemote()
                } catch {
                    bannerMessage = ErrorCopy.app(error as? AppError ?? .unknown(requestID: "")).message
                }
            }
        } catch {
            bannerMessage = String(localized: "邀请码不对，或不能填自己的")
        }
    }

    func selectPeer(_ peer: SocialPeerFixture) {
        guard peer.kind == .friend else { return }
        pendingUnfriend = peer
    }

    func confirmUnfriend() {
        guard let pendingUnfriend else { return }
        peers.removeAll { $0.id == pendingUnfriend.id }
        self.pendingUnfriend = nil
        guard usesRemoteSocialAPI, let socialService, let friendID = UUID(uuidString: pendingUnfriend.id) else {
            return
        }
        Task {
            do {
                let clientID = try await stableClientID(for: P16P20ClientIDStore.removeFriendKey(friendID))
                let mutation = try await socialService.removeFriend(friendID: friendID, clientID: clientID)
                onPatch?(mutation.patch)
            } catch {
                bannerMessage = ErrorCopy.app(error as? AppError ?? .unknown(requestID: "")).message
                await refreshRemote()
            }
        }
    }

    func refreshRemote() async {
        guard usesRemoteSocialAPI, let socialService else { return }
        unreadOnlyFilter = true
        unreadCursor = nil
        do {
            let friends = try await fetchAllFriends(using: socialService)
            let cards = try await fetchPostcards(using: socialService, unreadOnly: true)
            apply(friends: friends, postcards: cards)
            await cache(postcards: cards)
            onFriendCount?(friends.count)
            await refreshVisitLanes()
        } catch {
            if isOffline || (error as? AppError) == .networkUnavailable {
                await applyCachedPostcards(friendsFallback: peers)
            }
            bannerMessage = ErrorCopy.app(error as? AppError ?? .unknown(requestID: "")).message
        }
    }

    private func apply(friends: [Friend], postcards: [Postcard]) {
        if friends.isEmpty {
            phase = .noFriends
            peers = SocialDraftFixtures.npcPeers
        } else {
            peers = friends.map(Self.peer(from:))
            phase = postcards.contains(where: \.isUnread) ? .unreadPostcard : .friendsEmpty
        }
        self.postcards = postcards.map(Self.card(from:))
        if selectedPostcardID != nil, !self.postcards.contains(where: { $0.id == selectedPostcardID }) {
            selectedPostcardID = nil
        }
    }

    private static func peer(from friend: Friend) -> SocialPeerFixture {
        SocialPeerFixture(
            id: friend.friendID.uuidString,
            title: friend.spirit.title,
            subtitle: SocialPresentationRules.publicProfileLine(
                stage: friend.spirit.stage,
                status: friend.spirit.status
            ),
            kind: .friend,
            symbol: "sparkle",
            tint: .accent
        )
    }

    private static func card(from postcard: Postcard) -> SocialPostcardFixture {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return SocialPostcardFixture(
            id: postcard.id,
            senderTitle: postcard.senderTitle,
            timeLabel: formatter.string(from: postcard.createdAt),
            body: postcard.text,
            isUnread: postcard.isUnread,
            stageTitle: postcard.sender.map { SocialPresentationRules.footprintStageBadge($0.stage) },
            isNpc: postcard.npc != nil
        )
    }

    private func fetchAllFriends(using socialService: any SocialServiceProtocol) async throws -> [Friend] {
        var cursor: String?
        var items: [Friend] = []
        var retriedCursor = false
        while items.count < 500 {
            do {
                let page = try await socialService.listFriends(cursor: cursor, limit: 30)
                items.append(contentsOf: page.items)
                if page.hasMore, let next = page.nextCursor, !next.isEmpty {
                    cursor = next
                } else {
                    break
                }
            } catch let error as AppError where error == .invalidCursor && !retriedCursor {
                retriedCursor = true
                cursor = nil
                items = []
            }
        }
        return items
    }

    private func fetchPostcards(
        using socialService: any SocialServiceProtocol,
        unreadOnly: Bool
    ) async throws -> [Postcard] {
        if unreadOnly != unreadOnlyFilter {
            unreadCursor = nil
            unreadOnlyFilter = unreadOnly
        }
        var cursor: String? = unreadOnly ? unreadCursor : nil
        var items: [Postcard] = []
        var retriedCursor = false
        while items.count < 500 {
            do {
                let page = try await socialService.listPostcards(
                    unreadOnly: unreadOnly,
                    cursor: cursor,
                    limit: 30
                )
                items.append(contentsOf: page.items)
                if page.hasMore, let next = page.nextCursor, !next.isEmpty {
                    cursor = next
                    if unreadOnly {
                        unreadCursor = next
                    }
                } else {
                    unreadCursor = nil
                    break
                }
            } catch let error as AppError where error == .invalidCursor && !retriedCursor {
                retriedCursor = true
                cursor = nil
                unreadCursor = nil
                items = []
            }
        }
        return items
    }

    private func cache(postcards: [Postcard]) async {
        guard let localStore, let accountUserID else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        for postcard in postcards {
            guard let payload = try? encoder.encode(postcard) else { continue }
            try? await localStore.upsertPostcard(
                CachedPostcardRecord(
                    id: postcard.id,
                    accountUserID: accountUserID,
                    payloadData: payload,
                    isRead: !postcard.isUnread,
                    createdAt: postcard.createdAt
                )
            )
        }
    }

    private func applyCachedPostcards(friendsFallback: [SocialPeerFixture]) async {
        guard let localStore, let accountUserID else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let records = (try? await localStore.fetchPostcards(accountUserID: accountUserID)) ?? []
        let cards = records.compactMap { record -> Postcard? in
            try? decoder.decode(Postcard.self, from: record.payloadData)
        }
        if friendsFallback.contains(where: { $0.kind == .friend }) {
            let visible = cards.map(Self.card(from:))
            if !visible.isEmpty {
                postcards = visible
                phase = visible.contains(where: \.isUnread) ? .unreadPostcard : .friendsEmpty
            }
        }
    }

    private func stableClientID(for key: String) async throws -> UUID {
        if let clientIDs, let accountUserID {
            return try await clientIDs.clientID(for: key, accountUserID: accountUserID)
        }
        return UUID()
    }

    private func forgetClientID(_ key: String) async throws {
        guard let clientIDs, let accountUserID else { return }
        try await clientIDs.forget(key: key, accountUserID: accountUserID)
    }

    func previewEmpty() {
        phase = .noFriends
        peers = SocialDraftFixtures.npcPeers
        postcards = []
        selectedPostcardID = nil
        visitEnabled = true
    }

    func previewFriendsEmpty() {
        phase = .friendsEmpty
        peers = SocialDraftFixtures.friendPeers
        postcards = []
        selectedPostcardID = nil
        visitEnabled = true
    }

    func previewUnread() {
        phase = .unreadPostcard
        peers = SocialDraftFixtures.friendPeers
        postcards = [SocialDraftFixtures.unreadPostcard]
        selectedPostcardID = nil
        visitEnabled = true
    }

    func previewVisitOff() {
        visitEnabled = false
    }
}
