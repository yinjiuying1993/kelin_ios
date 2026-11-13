import SwiftUI
import UIKit

struct SpiritChatThread: Identifiable, Equatable {
    let id: String
    let spiritID: String
    let name: String
    let preview: String
    let time: String
    var unread: Int
    let avatarURL: String?
    let available: Bool
}

enum SpiritChatListTime {
    static func label(
        for date: Date,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> String {
        if calendar.isDate(date, inSameDayAs: now) {
            return timeFormatter(calendar).string(from: date)
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: now)),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return String(localized: "昨天")
        }
        if calendar.isDate(date, equalTo: now, toGranularity: .year) {
            return monthDayFormatter(calendar).string(from: date)
        }
        return yearFormatter(calendar).string(from: date)
    }

    static func dayLabel(
        for date: Date,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> String {
        if calendar.isDate(date, inSameDayAs: now) {
            return String(localized: "今天")
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: now)),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return String(localized: "昨天")
        }
        if calendar.isDate(date, equalTo: now, toGranularity: .year) {
            return monthDayFormatter(calendar).string(from: date)
        }
        return yearFormatter(calendar).string(from: date)
    }

    private static func timeFormatter(_ calendar: Calendar) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "HH:mm"
        return formatter
    }

    private static func monthDayFormatter(_ calendar: Calendar) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "M月d日"
        return formatter
    }

    private static func yearFormatter(_ calendar: Calendar) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy年M月d日"
        return formatter
    }
}

@MainActor
@Observable
final class SpiritChatListViewModel {
    private(set) var threads: [SpiritChatThread] = []
    private(set) var unreadTotal = 0
    private(set) var isLoading = true
    private(set) var failed = false

    private let remote: (any SpiritChatRemoteService)?
    private var nextCursor: String?
    private var hasMore = false
    private var isLoadingMore = false
    private var localThreads: [String: SpiritChatThread] = [:]

    init(remote: (any SpiritChatRemoteService)?) {
        self.remote = remote
    }

    func load() async {
        guard let remote else {
            isLoading = false
            failed = threads.isEmpty
            return
        }
        do {
            let page = try await remote.list(cursor: nil)
            threads = page.items.map(Self.thread)
            let serverIDs = Set(threads.map(\.id))
            for id in serverIDs {
                localThreads[id] = nil
            }
            for row in localThreads.values where !serverIDs.contains(row.id) {
                threads.insert(row, at: 0)
            }
            unreadTotal = page.unreadTotal
            hasMore = page.hasMore
            nextCursor = page.nextCursor
            failed = false
        } catch {
            if threads.isEmpty {
                failed = true
            }
        }
        isLoading = false
    }

    func applyRead(_ update: SpiritChatThreadReadUpdate) {
        let id = update.threadID.uuidString
        guard let index = threads.firstIndex(where: { $0.id == id }) else { return }
        let previous = threads[index].unread
        threads[index].unread = update.unread
        if var row = localThreads[id] {
            row.unread = update.unread
            localThreads[id] = row
        }
        guard previous != update.unread else { return }
        unreadTotal = max(0, unreadTotal - (previous - update.unread))
    }

    func hide(_ threadID: UUID) {
        let id = threadID.uuidString
        guard let unread = threads.first(where: { $0.id == id })?.unread else { return }
        threads.removeAll { $0.id == id }
        localThreads[id] = nil
        unreadTotal = max(0, unreadTotal - unread)
    }

    func reveal(_ item: SpiritChatThreadReveal) {
        let id = item.threadID.uuidString
        guard !threads.contains(where: { $0.id == id }) else { return }
        let row = SpiritChatThread(
            id: id,
            spiritID: item.spiritID.uuidString,
            name: item.displayName,
            preview: item.text,
            time: item.createdAt.map { SpiritChatListTime.label(for: $0) } ?? "",
            unread: item.unread,
            avatarURL: item.avatarURL,
            available: item.available
        )
        localThreads[id] = row
        threads.insert(row, at: 0)
        unreadTotal += item.unread
        failed = false
        isLoading = false
    }

    func applyProfile(_ update: SpiritChatProfileUpdate) {
        let id = update.threadID.uuidString
        guard let index = threads.firstIndex(where: { $0.id == id }) else { return }
        let current = threads[index]
        let trimmedName = update.displayName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let row = SpiritChatThread(
            id: current.id,
            spiritID: update.peerSpiritID?.uuidString ?? current.spiritID,
            name: trimmedName.isEmpty ? current.name : trimmedName,
            preview: update.previewText ?? current.preview,
            time: current.time,
            unread: current.unread,
            avatarURL: update.includesAvatarURL ? update.avatarURL : current.avatarURL,
            available: update.available ?? current.available
        )
        threads[index] = row
        if localThreads[id] != nil {
            localThreads[id] = row
        }
    }

    func noteIncoming(_ incoming: SpiritChatIncomingMessage) {
        let id = incoming.threadID.uuidString
        guard let index = threads.firstIndex(where: { $0.id == id }) else { return }
        let current = threads[index]
        let row = SpiritChatThread(
            id: current.id,
            spiritID: current.spiritID,
            name: current.name,
            preview: incoming.message.text,
            time: current.time,
            unread: current.unread,
            avatarURL: current.avatarURL,
            available: current.available
        )
        threads.remove(at: index)
        threads.insert(row, at: 0)
        if localThreads[id] != nil {
            localThreads[id] = row
        }
    }

    func upsert(_ item: SpiritChatListItem) {
        let id = item.threadID.uuidString
        let previous = threads.first { $0.id == id }
        let trimmedName = item.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let row = SpiritChatThread(
            id: id,
            spiritID: item.spiritID.uuidString,
            name: trimmedName.isEmpty ? (previous?.name ?? item.displayName) : trimmedName,
            preview: item.text,
            time: SpiritChatListTime.label(for: item.createdAt),
            unread: previous?.unread ?? item.unread,
            avatarURL: item.avatarURL ?? previous?.avatarURL,
            available: item.peerAvailable
        )
        localThreads[id] = row
        threads.removeAll { $0.id == id }
        threads.insert(row, at: 0)
        failed = false
        isLoading = false
    }

    func loadMoreIfNeeded(currentID: String) async {
        guard hasMore, !isLoadingMore, threads.last?.id == currentID, let remote, let nextCursor else {
            return
        }
        isLoadingMore = true
        defer { isLoadingMore = false }
        do {
            let page = try await remote.list(cursor: nextCursor)
            let existing = Set(threads.map(\.id))
            threads.append(contentsOf: page.items.map(Self.thread).filter { !existing.contains($0.id) })
            unreadTotal = page.unreadTotal
            hasMore = page.hasMore
            self.nextCursor = page.nextCursor
        } catch {
            return
        }
    }

    private static func thread(_ item: SpiritChatListItem) -> SpiritChatThread {
        SpiritChatThread(
            id: item.threadID.uuidString,
            spiritID: item.spiritID.uuidString,
            name: item.displayName,
            preview: item.text,
            time: SpiritChatListTime.label(for: item.createdAt),
            unread: item.unread,
            avatarURL: item.avatarURL,
            available: item.peerAvailable
        )
    }
}

struct SpiritChatListHostView: View {
    let hasSpirit: Bool
    let chatService: (any SpiritChatRemoteService)?
    let gapFillGeneration: Int
    var ackToken = 0
    var acks: [SpiritChatAck] = []
    var listToken = 0
    var listItems: [SpiritChatListItem] = []
    var readToken = 0
    var readUpdates: [SpiritChatThreadReadUpdate] = []
    var visibilityToken = 0
    var visibilityEvents: [SpiritChatVisibilityEvent] = []
    var profileToken = 0
    var profiles: [SpiritChatProfileUpdate] = []
    var incomingToken = 0
    var incomingMessages: [SpiritChatIncomingMessage] = []
    var onSend: (SpiritChatPendingSend) -> Void = { _ in }
    var onMarkRead: (UUID) -> Void = { _ in }
    var onEndRead: () -> Void = {}
    var onClear: (UUID) -> Void = { _ in }
    let onRoom: () -> Void
    let onCraft: () -> Void
    let onAsk: () -> Void

    @State private var opened: SpiritChatThread?

    var body: some View {
        if hasSpirit {
            NavigationStack {
                SpiritChatListView(
                    remote: chatService,
                    gapFillGeneration: gapFillGeneration,
                    listToken: listToken,
                    listItems: listItems,
                    readToken: readToken,
                    readUpdates: readUpdates,
                    visibilityToken: visibilityToken,
                    visibilityEvents: visibilityEvents,
                    profileToken: profileToken,
                    profiles: profiles,
                    incomingToken: incomingToken,
                    incomingMessages: incomingMessages,
                    onClear: onClear,
                    onRoom: onRoom,
                    onCraft: onCraft,
                    onAsk: onAsk,
                    onOpen: { opened = $0 }
                )
                .navigationDestination(isPresented: Binding(
                    get: { opened != nil },
                    set: { if !$0 { opened = nil } }
                )) {
                    if let opened {
                        SpiritChatView(
                            spiritID: opened.spiritID,
                            peerName: opened.name,
                            remote: chatService,
                            gapFillGeneration: gapFillGeneration,
                            ackToken: ackToken,
                            acks: acks,
                            profileToken: profileToken,
                            profiles: profiles,
                            incomingToken: incomingToken,
                            incomingMessages: incomingMessages,
                            onSend: onSend,
                            onMarkRead: onMarkRead,
                            onEndRead: onEndRead,
                            onBack: { self.opened = nil },
                            onOpenPeer: { self.opened = nil }
                        )
                    }
                }
            }
        } else {
            V3SpiritRequiredView(
                module: .messages,
                onRoom: onRoom,
                onCraft: onCraft,
                onAsk: onAsk,
                onMessages: {}
            )
        }
    }
}

struct SpiritChatListView: View {
    let onRoom: () -> Void
    let onCraft: () -> Void
    let onAsk: () -> Void
    var gapFillGeneration = 0
    var listToken = 0
    var listItems: [SpiritChatListItem] = []
    var readToken = 0
    var readUpdates: [SpiritChatThreadReadUpdate] = []
    var visibilityToken = 0
    var visibilityEvents: [SpiritChatVisibilityEvent] = []
    var profileToken = 0
    var profiles: [SpiritChatProfileUpdate] = []
    var incomingToken = 0
    var incomingMessages: [SpiritChatIncomingMessage] = []
    var onClear: (UUID) -> Void = { _ in }
    var onOpen: (SpiritChatThread) -> Void = { _ in }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false
    @State private var model: SpiritChatListViewModel
    @State private var appliedListCount = 0
    @State private var appliedReadCount = 0
    @State private var appliedVisibilityCount = 0
    @State private var appliedProfileCount = 0
    @State private var appliedIncomingCount = 0
    @State private var pendingDelete: SpiritChatThread?

    init(
        remote: (any SpiritChatRemoteService)?,
        gapFillGeneration: Int = 0,
        listToken: Int = 0,
        listItems: [SpiritChatListItem] = [],
        readToken: Int = 0,
        readUpdates: [SpiritChatThreadReadUpdate] = [],
        visibilityToken: Int = 0,
        visibilityEvents: [SpiritChatVisibilityEvent] = [],
        profileToken: Int = 0,
        profiles: [SpiritChatProfileUpdate] = [],
        incomingToken: Int = 0,
        incomingMessages: [SpiritChatIncomingMessage] = [],
        onClear: @escaping (UUID) -> Void = { _ in },
        onRoom: @escaping () -> Void,
        onCraft: @escaping () -> Void,
        onAsk: @escaping () -> Void,
        onOpen: @escaping (SpiritChatThread) -> Void = { _ in }
    ) {
        self.onRoom = onRoom
        self.onCraft = onCraft
        self.onAsk = onAsk
        self.gapFillGeneration = gapFillGeneration
        self.listToken = listToken
        self.listItems = listItems
        self.readToken = readToken
        self.readUpdates = readUpdates
        self.visibilityToken = visibilityToken
        self.visibilityEvents = visibilityEvents
        self.profileToken = profileToken
        self.profiles = profiles
        self.incomingToken = incomingToken
        self.incomingMessages = incomingMessages
        self.onClear = onClear
        self.onOpen = onOpen
        _model = State(initialValue: SpiritChatListViewModel(remote: remote))
    }

    var body: some View {
        VStack(spacing: 0) {
            if model.isLoading && model.threads.isEmpty {
                Spacer(minLength: 0)
                ProgressView()
                Spacer(minLength: 0)
            } else if model.threads.isEmpty {
                Spacer(minLength: 0)
                emptyMark
                Text(model.failed ? String(localized: "这次没有读到") : String(localized: "暂无消息"))
                    .font(.system(size: 15))
                    .foregroundStyle(KelinColor.textSecondary)
                    .tracking(0.6)
                    .padding(.top, KelinSpacing.section)
                Spacer(minLength: 0)
            } else {
                title
                threadList
            }
            RoomDockView(
                primaryAction: .chat,
                selection: .messages,
                chrome: .tabBar,
                onPrimary: onRoom,
                onCraft: onCraft,
                onAsk: onAsk,
                onMessages: {},
                unreadCount: model.unreadTotal
            )
            .padding(.horizontal, KelinSpacing.pageHorizontal)
            .padding(.bottom, KelinSpacing.standard)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KelinColor.backgroundBase)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .task {
            applyIncomingListItems()
            await model.load()
        }
        .onChange(of: gapFillGeneration) { _, generation in
            guard generation > 0 else { return }
            Task { await model.load() }
        }
        .onChange(of: listToken) { _, _ in
            applyIncomingListItems()
        }
        .onChange(of: readToken) { _, _ in
            applyIncomingReads()
        }
        .onChange(of: visibilityToken) { _, _ in
            applyIncomingVisibility()
        }
        .onChange(of: profileToken) { _, _ in
            applyIncomingProfiles()
        }
        .onChange(of: incomingToken) { _, _ in
            applyLiveListMessages()
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 3.8).repeatForever(autoreverses: true)) {
                floating = true
            }
        }
    }

    private func applyIncomingListItems() {
        if listItems.count < appliedListCount {
            appliedListCount = listItems.count
        }
        guard listItems.count > appliedListCount else { return }
        for item in listItems[appliedListCount...] {
            model.upsert(item)
        }
        appliedListCount = listItems.count
    }

    private func applyIncomingReads() {
        if readUpdates.count < appliedReadCount {
            appliedReadCount = readUpdates.count
        }
        guard readUpdates.count > appliedReadCount else { return }
        for update in readUpdates[appliedReadCount...] {
            model.applyRead(update)
        }
        appliedReadCount = readUpdates.count
    }

    private func applyIncomingVisibility() {
        if visibilityEvents.count < appliedVisibilityCount {
            appliedVisibilityCount = visibilityEvents.count
        }
        guard visibilityEvents.count > appliedVisibilityCount else { return }
        for event in visibilityEvents[appliedVisibilityCount...] {
            switch event {
            case let .hidden(threadID):
                model.hide(threadID)
            case let .revealed(item):
                model.reveal(item)
            }
        }
        appliedVisibilityCount = visibilityEvents.count
    }

    private func applyIncomingProfiles() {
        if profiles.count < appliedProfileCount {
            appliedProfileCount = profiles.count
        }
        guard profiles.count > appliedProfileCount else { return }
        for update in profiles[appliedProfileCount...] {
            model.applyProfile(update)
        }
        appliedProfileCount = profiles.count
    }

    private func applyLiveListMessages() {
        if incomingMessages.count < appliedIncomingCount {
            appliedIncomingCount = incomingMessages.count
        }
        guard incomingMessages.count > appliedIncomingCount else { return }
        for incoming in incomingMessages[appliedIncomingCount...] {
            model.noteIncoming(incoming)
        }
        appliedIncomingCount = incomingMessages.count
    }

    private var title: some View {
        Text(String(localized: "消息"))
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(KelinColor.textPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 64)
            .accessibilityAddTraits(.isHeader)
    }

    private var threadList: some View {
        List {
            Section {
                ForEach(model.threads) { thread in
                    threadRow(thread)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                pendingDelete = thread
                            } label: {
                                Text(String(localized: "删除"))
                            }
                            .tint(KelinColor.danger)
                        }
                        .listRowInsets(EdgeInsets(top: 5, leading: KelinSpacing.pageHorizontal, bottom: 5, trailing: KelinSpacing.pageHorizontal))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .task {
                            await model.loadMoreIfNeeded(currentID: thread.id)
                        }
                }
                footer
                    .listRowInsets(EdgeInsets(top: 0, leading: KelinSpacing.pageHorizontal, bottom: KelinSpacing.section, trailing: KelinSpacing.pageHorizontal))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
        .background(KelinColor.backgroundBase)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .alert(
            String(localized: "删除这场聊天？只从你这里消失。"),
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            )
        ) {
            Button(String(localized: "删除"), role: .destructive) {
                confirmDelete()
            }
            Button(String(localized: "取消"), role: .cancel) {
                pendingDelete = nil
            }
        }
    }

    private func threadRow(_ thread: SpiritChatThread) -> some View {
        Button {
            onOpen(thread)
        } label: {
            rowContent(thread)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityText(thread))
    }

    private func confirmDelete() {
        guard let pendingDelete, let threadID = UUID(uuidString: pendingDelete.id) else {
            self.pendingDelete = nil
            return
        }
        self.pendingDelete = nil
        guard SpiritChatClearRules.pending(threadID: threadID, confirmed: true) != nil else { return }
        onClear(threadID)
    }

    private func rowContent(_ thread: SpiritChatThread) -> some View {
        HStack(spacing: 14) {
            avatar(thread)
            VStack(alignment: .leading, spacing: thread.available ? 2 : 4) {
                HStack(alignment: .firstTextBaseline) {
                    HStack(spacing: KelinSpacing.small) {
                        Text(thread.name)
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(thread.available ? KelinColor.textPrimary : KelinColor.textSecondary)
                            .lineLimit(1)
                        if !thread.available {
                            Text(String(localized: "离散"))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(KelinColor.surfaceSecondary)
                                .clipShape(Capsule())
                        }
                    }
                    Spacer(minLength: KelinSpacing.small)
                    Text(thread.time)
                        .font(.system(size: 13, weight: thread.unread > 0 ? .medium : .regular))
                        .foregroundStyle(thread.unread > 0 ? KelinColor.accent : KelinColor.textSecondary.opacity(0.6))
                }
                if thread.available {
                    Text(thread.preview)
                        .font(.system(size: 14))
                        .foregroundStyle(KelinColor.textSecondary)
                        .lineLimit(1)
                } else {
                    HStack(spacing: 4) {
                        Image(systemName: "heart.slash")
                            .font(.system(size: 12))
                        Text(String(localized: "这只精灵已经不在"))
                            .font(.system(size: 13))
                    }
                    .foregroundStyle(KelinColor.danger.opacity(0.9))
                }
            }
            if thread.unread > 0 {
                Text(thread.unread > 99 ? "99+" : "\(thread.unread)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
                    .padding(.horizontal, 6)
                    .frame(minWidth: 20, minHeight: 20)
                    .background(KelinColor.accent)
                    .clipShape(Capsule())
                    .shadow(color: KelinColor.accent.opacity(0.45), radius: 6)
            }
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary.opacity(thread.available ? 1 : 0.7))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .opacity(thread.available ? 1 : 0.8)
    }

    private func avatar(_ thread: SpiritChatThread) -> some View {
        SpiritChatAvatar(urlString: thread.avatarURL, highlighted: thread.unread > 0)
            .overlay(alignment: .bottomTrailing) {
                if thread.unread > 0 {
                    Circle()
                        .fill(KelinColor.accent)
                        .frame(width: 12, height: 12)
                        .overlay {
                            Circle().stroke(KelinColor.surfacePrimary, lineWidth: 2)
                        }
                }
            }
    }

    private func accessibilityText(_ thread: SpiritChatThread) -> String {
        if thread.available {
            return String(localized: "\(thread.name)，\(thread.preview)，\(thread.time)")
        }
        return String(localized: "\(thread.name)，这只精灵已经不在")
    }

    private var footer: some View {
        VStack(spacing: KelinSpacing.small) {
            Circle()
                .fill(KelinColor.accent.opacity(0.4))
                .frame(width: 4, height: 4)
            Text(String(localized: "只字片语 · 刻印在此"))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.4))
                .tracking(4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, KelinSpacing.largeSection)
        .padding(.bottom, KelinSpacing.standard)
    }

    private var emptyMark: some View {
        ZStack {
            Circle()
                .fill(KelinColor.accent.opacity(0.22))
                .frame(width: 168, height: 168)
                .blur(radius: 28)

            SpiritChatEmptyMark()
                .frame(width: 200, height: 200)
                .offset(y: reduceMotion || !floating ? 0 : -6)
        }
        .frame(width: 200, height: 200)
        .accessibilityHidden(true)
    }
}

struct SpiritChatAvatar: View {
    let urlString: String?
    let highlighted: Bool
    var size: CGFloat = 48
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            Circle()
                .fill(highlighted ? KelinColor.accentSurface : KelinColor.surfaceSecondary)
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                HStack(spacing: size > 36 ? 8 : 4) {
                    Circle().fill(Color.white).frame(width: size > 36 ? 5 : 3, height: size > 36 ? 5 : 3)
                    Circle().fill(Color.white).frame(width: size > 36 ? 5 : 3, height: size > 36 ? 5 : 3)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .task(id: urlString) {
            image = nil
            guard let urlString, let url = URL(string: urlString) else { return }
            guard let (data, response) = try? await URLSession.shared.data(from: url),
                  let http = response as? HTTPURLResponse,
                  http.statusCode == 200,
                  let loaded = UIImage(data: data)
            else {
                return
            }
            image = loaded
        }
    }
}

private struct SpiritChatEmptyMark: View {
    var body: some View {
        Canvas { context, size in
            let scale = size.width / 400
            context.scaleBy(x: scale, y: scale)

            let glow = Gradient(stops: [
                .init(color: KelinColor.accent.opacity(0.32), location: 0),
                .init(color: KelinColor.accentSurface.opacity(0.18), location: 0.5),
                .init(color: KelinColor.backgroundBase.opacity(0), location: 1),
            ])
            context.fill(
                Path(ellipseIn: CGRect(x: 20, y: 20, width: 360, height: 360)),
                with: .radialGradient(glow, center: CGPoint(x: 200, y: 200), startRadius: 0, endRadius: 180)
            )

            var orbit = Path(ellipseIn: CGRect(x: 52, y: 52, width: 296, height: 296))
            context.stroke(
                orbit,
                with: .color(KelinColor.accent.opacity(0.45)),
                style: StrokeStyle(lineWidth: 1.2, dash: [4, 8])
            )
            orbit = Path(ellipseIn: CGRect(x: 38, y: 38, width: 324, height: 324))
            context.stroke(
                orbit,
                with: .color(KelinColor.accent.opacity(0.28)),
                style: StrokeStyle(lineWidth: 0.8, dash: [1, 14])
            )

            let disc = Path(ellipseIn: CGRect(x: 74, y: 74, width: 252, height: 252))
            context.fill(
                disc,
                with: .radialGradient(
                    Gradient(colors: [
                        KelinColor.surfaceSecondary,
                        KelinColor.surfacePrimary,
                        KelinColor.backgroundBase,
                    ]),
                    center: CGPoint(x: 160, y: 150),
                    startRadius: 8,
                    endRadius: 140
                )
            )
            context.stroke(disc, with: .color(Color.white.opacity(0.08)), lineWidth: 1.5)
            context.stroke(disc, with: .color(KelinColor.accent.opacity(0.25)), lineWidth: 1)

            var bubble = Path()
            bubble.move(to: CGPoint(x: 148, y: 182))
            bubble.addCurve(to: CGPoint(x: 214, y: 118), control1: CGPoint(x: 148, y: 142), control2: CGPoint(x: 176, y: 118))
            bubble.addCurve(to: CGPoint(x: 278, y: 182), control1: CGPoint(x: 252, y: 118), control2: CGPoint(x: 278, y: 142))
            bubble.addCurve(to: CGPoint(x: 246, y: 233), control1: CGPoint(x: 278, y: 204), control2: CGPoint(x: 266, y: 222))
            bubble.addLine(to: CGPoint(x: 248, y: 255))
            bubble.addLine(to: CGPoint(x: 222, y: 243))
            bubble.addCurve(to: CGPoint(x: 214, y: 244), control1: CGPoint(x: 219, y: 244), control2: CGPoint(x: 216, y: 244))
            bubble.addCurve(to: CGPoint(x: 148, y: 182), control1: CGPoint(x: 176, y: 244), control2: CGPoint(x: 148, y: 220))
            bubble.closeSubpath()
            context.fill(bubble, with: .color(KelinColor.backgroundCenter.opacity(0.92)))
            context.stroke(bubble, with: .color(KelinColor.primaryTint.opacity(0.55)), lineWidth: 2)

            let core = Path(ellipseIn: CGRect(x: 179, y: 150, width: 68, height: 60))
            context.fill(
                core,
                with: .radialGradient(
                    Gradient(colors: [Color.white, KelinColor.primaryTint, KelinColor.accent, KelinColor.accentSurface.opacity(0)]),
                    center: CGPoint(x: 200, y: 172),
                    startRadius: 2,
                    endRadius: 36
                )
            )
            for x in [195.0, 213.0, 231.0] {
                context.fill(
                    Path(ellipseIn: CGRect(x: x - 3.2, y: 176.8, width: 6.4, height: 6.4)),
                    with: .color(.white)
                )
            }

            var star = Path()
            star.move(to: CGPoint(x: 268, y: 111))
            star.addQuadCurve(to: CGPoint(x: 283, y: 126), control: CGPoint(x: 269, y: 123))
            star.addQuadCurve(to: CGPoint(x: 268, y: 141), control: CGPoint(x: 269, y: 129))
            star.addQuadCurve(to: CGPoint(x: 253, y: 126), control: CGPoint(x: 267, y: 129))
            star.addQuadCurve(to: CGPoint(x: 268, y: 111), control: CGPoint(x: 267, y: 123))
            context.fill(star, with: .color(KelinColor.textPrimary))

            var spark = Path()
            spark.move(to: CGPoint(x: 132, y: 232))
            spark.addQuadCurve(to: CGPoint(x: 140, y: 240), control: CGPoint(x: 132.5, y: 238.5))
            spark.addQuadCurve(to: CGPoint(x: 132, y: 248), control: CGPoint(x: 132.5, y: 241.5))
            spark.addQuadCurve(to: CGPoint(x: 124, y: 240), control: CGPoint(x: 131.5, y: 241.5))
            spark.addQuadCurve(to: CGPoint(x: 132, y: 232), control: CGPoint(x: 131.5, y: 238.5))
            context.fill(spark, with: .color(KelinColor.accentCold.opacity(0.8)))
        }
    }
}
