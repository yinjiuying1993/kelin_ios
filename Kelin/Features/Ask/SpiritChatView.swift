import SwiftUI
import UIKit

enum SpiritChatComposer {
    static let limit = 500

    static func canSend(_ raw: String) -> Bool {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && raw.count <= limit && trimmed.count <= limit
    }
}

enum SpiritChatTranscriptItem: Identifiable, Equatable {
    case day(String)
    case time(String, id: UUID)
    case message(SpiritChatMessage)

    var id: String {
        switch self {
        case let .day(label):
            "day-\(label)"
        case let .time(_, id):
            "time-\(id.uuidString)"
        case let .message(message):
            message.id.uuidString
        }
    }
}

enum SpiritChatTranscript {
    static func items(
        _ messages: [SpiritChatMessage],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [SpiritChatTranscriptItem] {
        let ordered = messages.sorted { lhs, rhs in
            let leftPending = lhs.pendingClientID != nil
            let rightPending = rhs.pendingClientID != nil
            if leftPending != rightPending {
                return !leftPending
            }
            if leftPending && rightPending {
                return lhs.createdAt < rhs.createdAt
            }
            return lhs.seq < rhs.seq
        }
        var rows: [SpiritChatTranscriptItem] = []
        var lastDay: Date?
        var lastMinute: Date?
        for message in ordered {
            let stamp = message.hasServerTime ? message.createdAt : now
            let day = calendar.startOfDay(for: stamp)
            if lastDay != day {
                rows.append(.day(SpiritChatListTime.dayLabel(for: stamp, now: now, calendar: calendar)))
                lastDay = day
                lastMinute = nil
            }
            if message.hasServerTime,
               lastMinute == nil || !calendar.isDate(message.createdAt, equalTo: lastMinute!, toGranularity: .minute) {
                rows.append(.time(SpiritChatListTime.label(for: message.createdAt, now: now, calendar: calendar), id: message.id))
                lastMinute = message.createdAt
            }
            rows.append(.message(message))
        }
        return rows
    }
}

@MainActor
@Observable
final class SpiritChatViewModel {
    private(set) var peerName: String
    private(set) var messages: [SpiritChatMessage] = []
    private(set) var threadID: UUID?
    private(set) var peerAvailable = true
    private(set) var peerAvatarURL: String?
    private(set) var ownAvatarURL: String?
    private(set) var isLoading = true
    private(set) var isLoadingOlder = false
    private(set) var missing = false
    private(set) var failed = false
    private(set) var olderFailed = false
    private(set) var hasMore = false
    private var nextCursor: String?
    private let spiritID: String
    private let remote: (any SpiritChatRemoteService)?
    private var localDeliveries: [UUID: SpiritChatMessage] = [:]
    private var liveMessages: [UUID: SpiritChatIncomingMessage] = [:]

    init(spiritID: String, peerName: String, remote: (any SpiritChatRemoteService)?) {
        self.spiritID = spiritID
        self.peerName = peerName
        self.remote = remote
    }

    var canCompose: Bool {
        peerAvailable && !missing && !isLoading && !failed
    }

    func load() async {
        guard let remote, let spiritUUID = UUID(uuidString: spiritID) else {
            missing = true
            threadID = nil
            messages = []
            isLoading = false
            return
        }
        isLoading = true
        failed = false
        missing = false
        defer { isLoading = false }
        do {
            let opened = try await remote.open(spiritID: spiritUUID)
            apply(opened)
            let pending = messages.filter { $0.pendingClientID != nil }
            let retained = pending + Array(localDeliveries.values) + liveMessages(for: opened.threadID)
            guard let threadID = opened.threadID else {
                messages = Self.merged([], with: retained)
                hasMore = false
                nextCursor = nil
                return
            }
            do {
                let page = try await remote.messages(threadID: threadID, cursor: nil)
                let server = opened.messages + page.items
                messages = Self.merged(server, with: retained)
                forgetDeliveries(includedIn: server)
                forgetLiveMessages(includedIn: server, threadID: threadID)
                hasMore = page.hasMore
                nextCursor = page.nextCursor
            } catch {
                messages = Self.merged(opened.messages, with: retained)
                forgetDeliveries(includedIn: opened.messages)
                forgetLiveMessages(includedIn: opened.messages, threadID: threadID)
                hasMore = opened.hasMore
                nextCursor = opened.nextCursor
                olderFailed = true
            }
        } catch let error as AppError where error == .notFound {
            missing = true
            threadID = nil
            messages = []
            peerAvailable = false
        } catch {
            failed = messages.isEmpty
        }
    }

    func loadOlder() async {
        guard let remote, let threadID, hasMore, let nextCursor, !nextCursor.isEmpty, !isLoadingOlder else {
            return
        }
        isLoadingOlder = true
        olderFailed = false
        defer { isLoadingOlder = false }
        do {
            let page = try await remote.messages(threadID: threadID, cursor: nextCursor)
            messages = Self.merged(messages, with: page.items)
            hasMore = page.hasMore
            self.nextCursor = page.nextCursor
        } catch {
            olderFailed = true
        }
    }

    static func merged(_ existing: [SpiritChatMessage], with incoming: [SpiritChatMessage]) -> [SpiritChatMessage] {
        var seenIDs = Set<UUID>()
        var seenSeqs = Set<Int>()
        var seenPending = Set<UUID>()
        var kept: [SpiritChatMessage] = []
        for message in existing + incoming {
            if let pendingID = message.pendingClientID {
                if seenPending.contains(pendingID) || seenIDs.contains(message.id) {
                    continue
                }
                seenPending.insert(pendingID)
                seenIDs.insert(message.id)
                kept.append(message)
                continue
            }
            if seenIDs.contains(message.id) || seenSeqs.contains(message.seq) {
                continue
            }
            seenIDs.insert(message.id)
            seenSeqs.insert(message.seq)
            kept.append(message)
        }
        return kept.sorted { lhs, rhs in
            let leftPending = lhs.pendingClientID != nil
            let rightPending = rhs.pendingClientID != nil
            if leftPending != rightPending {
                return !leftPending
            }
            return lhs.seq < rhs.seq
        }
    }

    func stageOutgoing(_ raw: String) -> SpiritChatPendingSend? {
        guard canCompose, SpiritChatComposer.canSend(raw), let peerSpiritID = UUID(uuidString: spiritID) else {
            return nil
        }
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let clientID = UUID()
        let pending = SpiritChatMessage(
            id: clientID,
            seq: 0,
            mine: true,
            text: text,
            createdAt: Date(),
            pendingClientID: clientID
        )
        messages = Self.merged(messages, with: [pending])
        return SpiritChatPendingSend(clientID: clientID, peerSpiritID: peerSpiritID, text: text)
    }

    func apply(_ ack: SpiritChatAck) -> SpiritChatSendFeedback? {
        switch ack {
        case let .delivered(delivery):
            let matchesPeer = delivery.peerSpiritID.uuidString.lowercased() == spiritID.lowercased()
            let matchesPending = messages.contains { $0.pendingClientID == delivery.clientID }
            guard matchesPeer || matchesPending else { return nil }
            messages.removeAll { $0.pendingClientID == delivery.clientID || $0.id == delivery.clientID }
            if delivery.threadID != nil {
                threadID = delivery.threadID
            }
            peerAvailable = delivery.available
            if !delivery.displayName.isEmpty {
                peerName = delivery.displayName
            }
            if delivery.avatarURL != nil {
                peerAvatarURL = delivery.avatarURL
            }
            let delivered = SpiritChatMessage(
                id: delivery.messageID,
                seq: delivery.seq,
                mine: true,
                text: delivery.text,
                createdAt: delivery.createdAt
            )
            messages = Self.merged(messages, with: [delivered])
            localDeliveries[delivery.messageID] = delivered
            return nil
        case let .rejected(clientID, code):
            guard let pending = messages.first(where: { $0.pendingClientID == clientID }) else {
                return nil
            }
            if SpiritChatSendRules.replays(code) {
                return nil
            }
            messages.removeAll { $0.pendingClientID == clientID }
            if code == "SPIRIT_UNAVAILABLE" {
                peerAvailable = false
            }
            return SpiritChatSendFeedback(draft: pending.text, notice: SpiritChatSendRules.notice(for: code))
        }
    }

    func apply(_ update: SpiritChatProfileUpdate) {
        let matchesThread = threadID == update.threadID
        let matchesPeer = update.peerSpiritID?.uuidString.lowercased() == spiritID.lowercased()
        guard matchesThread || matchesPeer else { return }
        let trimmedName = update.displayName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !trimmedName.isEmpty {
            peerName = trimmedName
        }
        if update.includesAvatarURL {
            peerAvatarURL = update.avatarURL
        }
        if let available = update.available {
            peerAvailable = available
        }
        if update.includesOwnAvatarURL {
            ownAvatarURL = update.ownAvatarURL
        }
    }

    func appendIncoming(_ incoming: SpiritChatIncomingMessage) {
        guard threadID == incoming.threadID else { return }
        liveMessages[incoming.message.id] = incoming
        messages = Self.merged(messages, with: [incoming.message])
    }

    private func liveMessages(for threadID: UUID?) -> [SpiritChatMessage] {
        guard let threadID else { return [] }
        return liveMessages.values.filter { $0.threadID == threadID }.map(\.message)
    }

    private func forgetLiveMessages(includedIn server: [SpiritChatMessage], threadID: UUID) {
        let serverIDs = Set(server.map(\.id))
        let serverSeqs = Set(server.map(\.seq))
        liveMessages = liveMessages.filter { id, incoming in
            incoming.threadID == threadID && !serverIDs.contains(id) && !serverSeqs.contains(incoming.message.seq)
        }
    }

    private func apply(_ opened: SpiritChatOpen) {
        peerName = opened.displayName
        threadID = opened.threadID
        peerAvailable = opened.peerAvailable
        peerAvatarURL = opened.avatarURL
        ownAvatarURL = opened.ownAvatarURL
    }

    private func forgetDeliveries(includedIn server: [SpiritChatMessage]) {
        let serverIDs = Set(server.map(\.id))
        for id in serverIDs {
            localDeliveries[id] = nil
        }
    }
}

struct SpiritChatView: View {
    let onBack: () -> Void
    let onOpenPeer: () -> Void

    @State private var draft = ""
    @State private var sendNotice: String?
    @State private var model: SpiritChatViewModel
    @FocusState private var draftFocused: Bool

    init(
        spiritID: String,
        peerName: String,
        remote: (any SpiritChatRemoteService)?,
        gapFillGeneration: Int = 0,
        ackToken: Int = 0,
        acks: [SpiritChatAck] = [],
        profileToken: Int = 0,
        profiles: [SpiritChatProfileUpdate] = [],
        incomingToken: Int = 0,
        incomingMessages: [SpiritChatIncomingMessage] = [],
        onSend: @escaping (SpiritChatPendingSend) -> Void = { _ in },
        onMarkRead: @escaping (UUID) -> Void = { _ in },
        onEndRead: @escaping () -> Void = {},
        onBack: @escaping () -> Void,
        onOpenPeer: @escaping () -> Void
    ) {
        self.onBack = onBack
        self.onOpenPeer = onOpenPeer
        self.gapFillGeneration = gapFillGeneration
        self.ackToken = ackToken
        self.acks = acks
        self.profileToken = profileToken
        self.profiles = profiles
        self.incomingToken = incomingToken
        self.incomingMessages = incomingMessages
        self.onSend = onSend
        self.onMarkRead = onMarkRead
        self.onEndRead = onEndRead
        _model = State(initialValue: SpiritChatViewModel(spiritID: spiritID, peerName: peerName, remote: remote))
    }

    private let gapFillGeneration: Int
    private let ackToken: Int
    private let acks: [SpiritChatAck]
    private let profileToken: Int
    private let profiles: [SpiritChatProfileUpdate]
    private let incomingToken: Int
    private let incomingMessages: [SpiritChatIncomingMessage]
    private let onSend: (SpiritChatPendingSend) -> Void
    private let onMarkRead: (UUID) -> Void
    private let onEndRead: () -> Void

    @State private var appliedAckCount = 0
    @State private var appliedProfileCount = 0

    var body: some View {
        VStack(spacing: 0) {
            header
            messageArea
            if !model.missing {
                composer
            }
        }
        .background(KelinColor.backgroundBase)
        .toolbar(.hidden, for: .navigationBar)
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .task {
            await model.load()
            applyLiveMessages()
            syncRead()
        }
        .onChange(of: gapFillGeneration) { _, generation in
            guard generation > 0 else { return }
            Task {
                await model.load()
                applyLiveMessages()
                syncRead()
            }
        }
        .onChange(of: ackToken) { _, _ in
            applyIncomingAcks()
            syncRead()
        }
        .onChange(of: profileToken) { _, _ in
            applyIncomingProfiles()
        }
        .onChange(of: incomingToken) { _, _ in
            applyLiveMessages()
            syncRead()
        }
        .onDisappear(perform: onEndRead)
    }

    private var header: some View {
        VStack(spacing: 4) {
            ZStack {
                Button(action: onOpenPeer) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(KelinColor.accent)
                            .frame(width: 6, height: 6)
                        Text(model.peerName)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(KelinColor.textPrimary)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(KelinColor.surfacePrimary)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(model.peerName)
                .accessibilityHint(String(localized: "查看精灵"))

                HStack {
                    Button(action: onBack) {
                        HStack(spacing: 2) {
                            Image(systemName: "chevron.backward")
                                .font(.system(size: 17, weight: .semibold))
                            Text(String(localized: "返回"))
                                .font(.system(size: 13))
                        }
                        .foregroundStyle(KelinColor.textSecondary)
                        .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(String(localized: "返回"))

                    Spacer(minLength: 0)
                }
            }
            if !model.peerAvailable && !model.missing {
                Text(String(localized: "这只精灵已经不在"))
                    .font(.system(size: 13))
                    .foregroundStyle(KelinColor.danger.opacity(0.9))
            }
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .padding(.bottom, KelinSpacing.compact)
        .padding(.top, KelinSpacing.xSmall)
        .background(KelinColor.backgroundBase.opacity(0.92))
    }

    private var messageArea: some View {
        ScrollView {
            if model.isLoading && model.messages.isEmpty && !model.missing {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 280)
            } else if model.missing {
                Text(String(localized: "找不到这场对话"))
                    .font(.system(size: 15))
                    .foregroundStyle(KelinColor.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 280)
            } else if model.failed {
                VStack(spacing: KelinSpacing.small) {
                    Text(String(localized: "这次没有取到。重试"))
                        .font(.system(size: 15))
                        .foregroundStyle(KelinColor.textSecondary)
                    Button(String(localized: "重试")) {
                        Task { await model.load() }
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(KelinColor.accent)
                }
                .frame(maxWidth: .infinity, minHeight: 280)
            } else if model.messages.isEmpty {
                Text(String(localized: "还没有说过话"))
                    .font(.system(size: 15))
                    .foregroundStyle(KelinColor.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 280)
            } else {
                LazyVStack(spacing: KelinSpacing.small) {
                    if model.hasMore || model.isLoadingOlder || model.olderFailed {
                        olderRow
                    }
                    ForEach(SpiritChatTranscript.items(model.messages)) { item in
                        transcriptRow(item)
                    }
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.vertical, KelinSpacing.standard)
            }
        }
        .scrollIndicators(.hidden)
        .scrollContentBackground(.hidden)
    }

    private var olderRow: some View {
        Group {
            if model.isLoadingOlder {
                Text(String(localized: "正在取更早的文字"))
            } else if model.olderFailed {
                Button(String(localized: "这次没有取到。重试")) {
                    Task { await model.loadOlder() }
                }
                .buttonStyle(.plain)
            } else {
                Color.clear
                    .frame(height: 1)
                    .onAppear {
                        Task { await model.loadOlder() }
                    }
            }
        }
        .font(.system(size: 13))
        .foregroundStyle(KelinColor.textSecondary)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func transcriptRow(_ item: SpiritChatTranscriptItem) -> some View {
        switch item {
        case let .day(label):
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(KelinColor.textSecondary)
                .frame(maxWidth: .infinity)
        case let .time(label, _):
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                .frame(maxWidth: .infinity)
        case let .message(message):
            messageBubble(message)
        }
    }

    private func messageBubble(_ message: SpiritChatMessage) -> some View {
        HStack(alignment: .bottom, spacing: KelinSpacing.small) {
            if message.mine {
                Spacer(minLength: 48)
            } else {
                bubbleAvatar(urlString: model.peerAvatarURL)
            }
            Text(message.text)
                .font(.system(size: 15))
                .foregroundStyle(KelinColor.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(message.mine ? KelinColor.accentSurface : KelinColor.surfacePrimary)
                .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
            if message.mine {
                bubbleAvatar(urlString: model.ownAvatarURL)
            } else {
                Spacer(minLength: 48)
            }
        }
    }

    private func bubbleAvatar(urlString: String?) -> some View {
        SpiritChatAvatar(urlString: urlString, highlighted: false, size: 28)
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: KelinSpacing.small) {
            VStack(alignment: .leading, spacing: KelinSpacing.small) {
                TextField(
                    String(localized: "输入文字..."),
                    text: $draft,
                    axis: .vertical
                )
                .focused($draftFocused)
                .lineLimit(1...4)
                .font(.system(size: 15))
                .foregroundStyle(KelinColor.textPrimary)
                .disabled(!model.canCompose)
                .onChange(of: draft) { _, _ in
                    sendNotice = nil
                }

                HStack {
                    Text("\(draft.count)/\(SpiritChatComposer.limit)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary)
                    Spacer(minLength: KelinSpacing.small)
                    Button(action: send) {
                        Text(String(localized: "发送"))
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(KelinColor.textPrimary)
                            .padding(.horizontal, 20)
                            .frame(height: 44)
                            .background(KelinColor.accent)
                            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(!model.canCompose || !SpiritChatComposer.canSend(draft))
                    .opacity(model.canCompose && SpiritChatComposer.canSend(draft) ? 1 : 0.45)
                }
            }
            .padding(KelinSpacing.compact)
            .background(KelinColor.surfacePrimary.opacity(model.canCompose ? 1 : 0.55))
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))

            if let notice = footerNotice {
                Text(notice)
                    .font(.system(size: 13))
                    .foregroundStyle(KelinColor.textSecondary)
                    .padding(.horizontal, KelinSpacing.xSmall)
            }
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .padding(.top, KelinSpacing.small)
        .padding(.bottom, KelinSpacing.compact)
        .background(KelinColor.backgroundBase)
    }

    private var footerNotice: String? {
        if draft.count > SpiritChatComposer.limit {
            return String(localized: "最多 500 字")
        }
        return sendNotice
    }

    private func applyIncomingAcks() {
        if acks.count < appliedAckCount {
            appliedAckCount = acks.count
        }
        guard acks.count > appliedAckCount else { return }
        var feedback: SpiritChatSendFeedback?
        for ack in acks[appliedAckCount...] {
            if let next = model.apply(ack) {
                feedback = next
            }
        }
        appliedAckCount = acks.count
        guard let feedback else { return }
        if draft.isEmpty {
            draft = feedback.draft
        }
        sendNotice = feedback.notice
    }

    private func applyIncomingProfiles() {
        if profiles.count < appliedProfileCount {
            appliedProfileCount = profiles.count
        }
        guard profiles.count > appliedProfileCount else { return }
        for update in profiles[appliedProfileCount...] {
            model.apply(update)
        }
        appliedProfileCount = profiles.count
    }

    private func applyLiveMessages() {
        for incoming in incomingMessages {
            model.appendIncoming(incoming)
        }
    }

    private func syncRead() {
        guard !model.isLoading else { return }
        if let threadID = model.threadID {
            onMarkRead(threadID)
        } else {
            onEndRead()
        }
    }

    private func send() {
        guard let pending = model.stageOutgoing(draft) else { return }
        draftFocused = false
        draft = ""
        sendNotice = nil
        onSend(pending)
    }
}
