import Foundation

enum SpiritChatSocketCommand: Equatable, Sendable {
    case connect
    case refreshThenConnect
    case stop
    case ignoreClose
}

enum SpiritChatSocketRules {
    static let pingText = "{\"type\":\"ping\"}"
    static let pingInterval: TimeInterval = 30
    static let replacedClose = 1000
    static let tokenExpiredClose = 4402
    static let heartbeatClose = 4403

    static func command(closeCode: Int, replacedBySelf: Bool) -> SpiritChatSocketCommand {
        switch closeCode {
        case replacedClose:
            return replacedBySelf ? .ignoreClose : .stop
        case tokenExpiredClose:
            return .refreshThenConnect
        case heartbeatClose:
            return .connect
        default:
            return .connect
        }
    }

    static func command(httpStatus: Int) -> SpiritChatSocketCommand? {
        switch httpStatus {
        case 401, 403:
            .refreshThenConnect
        default:
            nil
        }
    }

    static func keepsConnection(serverEventType _: String) -> Bool {
        true
    }
}

enum SpiritChatSocketEndpoint {
    static func url(baseURL: URL) -> URL? {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            return nil
        }
        switch components.scheme?.lowercased() {
        case "http":
            components.scheme = "ws"
        case "https":
            components.scheme = "wss"
        case "ws", "wss":
            break
        default:
            return nil
        }
        var path = components.path
        if path.hasSuffix("/") {
            path.removeLast()
        }
        components.path = path + "/api/v1/spirit-chats/stream"
        components.query = nil
        components.fragment = nil
        return components.url
    }
}

enum SpiritChatSocketFrame {
    static func eventType(in text: String) -> String? {
        guard let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = object["type"] as? String,
              !type.isEmpty
        else {
            return nil
        }
        return type
    }
}

@MainActor
final class SpiritChatConnection {
    typealias TokenProvider = @MainActor () async throws -> String

    private let tokenProvider: TokenProvider
    private let refreshSession: @MainActor () async throws -> Void
    private let onGapFill: @MainActor () -> Void
    private let onEvent: @MainActor (String) -> Void
    private let pingInterval: TimeInterval
    private let delegate = SpiritChatSocketDelegate()
    private var session: URLSession?
    private var task: URLSessionWebSocketTask?
    private var activeTaskIdentifier: Int?
    private var baseURL: URL?
    private var generation = 0
    private var intentionalStop = false
    private var openedBefore = false
    private var suspended = false
    private var reconnectAttempt = 0
    private var pingTask: Task<Void, Never>?
    private var reconnectTask: Task<Void, Never>?
    private var connectInFlight = false
    private var handledTaskIdentifier: Int?
    private var sendQueue = SpiritChatSendQueue()
    private var clearQueue = SpiritChatClearQueue()
    private var readGate = SpiritChatReadGate()
    private var replayTasks: [UUID: Task<Void, Never>] = [:]
    private var clearReplayTasks: [UUID: Task<Void, Never>] = [:]

    init(
        tokenProvider: @escaping TokenProvider,
        refreshSession: @escaping @MainActor () async throws -> Void,
        onGapFill: @escaping @MainActor () -> Void,
        onEvent: @escaping @MainActor (String) -> Void = { _ in },
        pingInterval: TimeInterval = SpiritChatSocketRules.pingInterval
    ) {
        self.tokenProvider = tokenProvider
        self.refreshSession = refreshSession
        self.onGapFill = onGapFill
        self.onEvent = onEvent
        self.pingInterval = pingInterval
        delegate.owner = self
    }

    func start(baseURL: URL) {
        if self.baseURL == baseURL,
           !suspended,
           !intentionalStop,
           task != nil || reconnectTask != nil || connectInFlight {
            return
        }
        self.baseURL = baseURL
        suspended = false
        intentionalStop = false
        connectInFlight = true
        generation += 1
        let generation = generation
        Task { await openSocket(generation: generation, refreshFirst: false) }
    }

    func stop(clearPending: Bool = false) {
        intentionalStop = true
        suspended = false
        generation += 1
        if clearPending {
            sendQueue = SpiritChatSendQueue()
            clearQueue = SpiritChatClearQueue()
            readGate.hide()
        }
        tearDown()
    }

    func resumeIfSuspended() {
        guard suspended, let baseURL else { return }
        start(baseURL: baseURL)
    }

    fileprivate func noteOpen(taskIdentifier: Int) {
        guard taskIdentifier == activeTaskIdentifier else { return }
        reconnectAttempt = 0
        let shouldFill = openedBefore
        openedBefore = true
        KelinLog.api.info("spirit_chat_open path=/api/v1/spirit-chats/stream")
        startPing()
        receiveNext()
        flushPendingSends()
        flushPendingClears()
        sendVisibleRead(isReconnect: shouldFill)
        if shouldFill {
            onGapFill()
        }
    }

    func enqueueClear(threadID: UUID) {
        enqueueClear(SpiritChatPendingClear(clientID: UUID(), threadID: threadID))
    }

    func enqueueClear(_ clear: SpiritChatPendingClear) {
        let queued = clearQueue.stage(clear)
        writeClear(queued)
        watchClear(queued)
    }

    func finishClear(threadID: UUID) {
        for clientID in clearQueue.finish(threadID: threadID) {
            clearReplayTasks[clientID]?.cancel()
            clearReplayTasks[clientID] = nil
        }
    }

    func showThread(_ threadID: UUID) {
        readGate.prepareShow(threadID: threadID)
        sendVisibleRead(isReconnect: false)
    }

    func hideThread() {
        readGate.hide()
    }

    private func sendVisibleRead(isReconnect: Bool) {
        guard let threadID = readGate.consumeSendOpportunity(socketOpen: task != nil, isReconnect: isReconnect),
              let frame = SpiritChatReadRules.frame(threadID: threadID)
        else {
            return
        }
        writeFrame(frame)
    }

    fileprivate func noteClose(code: Int, taskIdentifier: Int) {
        guard taskIdentifier == activeTaskIdentifier, taskIdentifier != handledTaskIdentifier, !intentionalStop else { return }
        handledTaskIdentifier = taskIdentifier
        KelinLog.api.info("spirit_chat_closed code=\(code)")
        retireActiveTask()
        switch SpiritChatSocketRules.command(closeCode: code, replacedBySelf: false) {
        case .ignoreClose:
            break
        case .stop:
            suspended = true
        case .connect:
            scheduleReconnect(refresh: false)
        case .refreshThenConnect:
            scheduleReconnect(refresh: true)
        }
    }

    fileprivate func noteComplete(status: Int?, failed: Bool, taskIdentifier: Int) {
        guard taskIdentifier == activeTaskIdentifier, taskIdentifier != handledTaskIdentifier, !intentionalStop else { return }
        if let status, SpiritChatSocketRules.command(httpStatus: status) == .refreshThenConnect {
            handledTaskIdentifier = taskIdentifier
            KelinLog.api.error("spirit_chat_handshake http_status=\(status)")
            retireActiveTask()
            scheduleReconnect(refresh: true)
            return
        }
        guard failed else { return }
        handledTaskIdentifier = taskIdentifier
        KelinLog.api.info("spirit_chat_disconnected")
        retireActiveTask()
        scheduleReconnect(refresh: false)
    }

    fileprivate func consume(_ text: String) {
        guard let type = SpiritChatSocketFrame.eventType(in: text) else { return }
        guard SpiritChatSocketRules.keepsConnection(serverEventType: type) else { return }
        KelinLog.api.debug("spirit_chat_event type=\(type)")
        if let ack = SpiritChatSendRules.ack(from: text) {
            _ = sendQueue.resolve(ack)
            if case let .rejected(clientID, _) = ack, sendQueue.send(clientID: clientID) == nil {
                replayTasks[clientID]?.cancel()
                replayTasks[clientID] = nil
            }
            if case let .delivered(delivery) = ack {
                replayTasks[delivery.clientID]?.cancel()
                replayTasks[delivery.clientID] = nil
            }
            if case let .rejected(clientID, code) = ack, SpiritChatSendRules.replays(code),
               let send = sendQueue.send(clientID: clientID) {
                write(send)
            }
        }
        onEvent(text)
    }

    func enqueue(_ send: SpiritChatPendingSend) {
        guard let frame = SpiritChatSendRules.frame(for: send) else { return }
        if sendQueue.stage(send) {
            writeFrame(frame)
            watch(send)
        } else if sendQueue.send(clientID: send.clientID)?.text == send.text {
            writeFrame(frame)
        }
    }

    private func openSocket(generation: Int, refreshFirst: Bool) async {
        guard generation == self.generation, let baseURL, let url = SpiritChatSocketEndpoint.url(baseURL: baseURL) else {
            connectInFlight = false
            return
        }
        if refreshFirst {
            do {
                try await refreshSession()
            } catch {
                KelinLog.api.error("spirit_chat_auth_refresh_failed")
                connectInFlight = false
                suspended = true
                return
            }
        }
        guard generation == self.generation else {
            connectInFlight = false
            return
        }
        do {
            let token = try await tokenProvider()
            guard generation == self.generation else {
                connectInFlight = false
                return
            }
            retireActiveTask()
            var request = URLRequest(url: url)
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            let session = URLSession(configuration: .default, delegate: delegate, delegateQueue: .main)
            self.session = session
            let task = session.webSocketTask(with: request)
            self.task = task
            activeTaskIdentifier = task.taskIdentifier
            connectInFlight = false
            task.resume()
        } catch {
            connectInFlight = false
            KelinLog.api.error("spirit_chat_auth_unavailable")
            scheduleReconnect(refresh: true)
        }
    }

    private func scheduleReconnect(refresh: Bool) {
        reconnectAttempt += 1
        let delay = min(pow(2, Double(reconnectAttempt - 1)), 15)
        let generation = generation
        reconnectTask?.cancel()
        reconnectTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard let self, !Task.isCancelled, generation == self.generation else { return }
            await self.openSocket(generation: generation, refreshFirst: refresh)
        }
    }

    private func flushPendingClears() {
        for clear in clearQueue.pending {
            writeClear(clear)
            watchClear(clear)
        }
    }

    private func writeClear(_ clear: SpiritChatPendingClear) {
        guard let frame = SpiritChatClearRules.frame(for: clear) else { return }
        writeFrame(frame)
    }

    private func watchClear(_ clear: SpiritChatPendingClear) {
        guard clearReplayTasks[clear.clientID] == nil else { return }
        clearReplayTasks[clear.clientID] = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(10))
                guard let self else { return }
                guard self.clearQueue.pending.contains(where: { $0.clientID == clear.clientID && $0.threadID == clear.threadID }) else {
                    return
                }
                self.writeClear(clear)
            }
        }
    }

    private func flushPendingSends() {
        for send in sendQueue.pending {
            write(send)
            watch(send)
        }
    }

    private func write(_ send: SpiritChatPendingSend) {
        guard let frame = SpiritChatSendRules.frame(for: send) else { return }
        writeFrame(frame)
    }

    private func writeFrame(_ frame: String) {
        task?.send(.string(frame)) { error in
            if error != nil {
                KelinLog.api.debug("spirit_chat_send_failed")
            }
        }
    }

    private func watch(_ send: SpiritChatPendingSend) {
        guard replayTasks[send.clientID] == nil else { return }
        replayTasks[send.clientID] = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(10))
                guard let self else { return }
                guard let pending = self.sendQueue.send(clientID: send.clientID), pending.text == send.text else {
                    return
                }
                self.write(pending)
            }
        }
    }

    private func startPing() {
        pingTask?.cancel()
        let taskIdentifier = activeTaskIdentifier
        pingTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, taskIdentifier == self.activeTaskIdentifier else { return }
                self.sendPing()
                try? await Task.sleep(for: .seconds(self.pingInterval))
            }
        }
    }

    private func sendPing() {
        task?.send(.string(SpiritChatSocketRules.pingText)) { error in
            if error != nil {
                KelinLog.api.debug("spirit_chat_ping_failed")
            }
        }
    }

    private func receiveNext() {
        let taskIdentifier = activeTaskIdentifier
        task?.receive { [weak self] result in
            Task { @MainActor in
                guard let self, taskIdentifier == self.activeTaskIdentifier else { return }
                switch result {
                case let .success(message):
                    switch message {
                    case let .string(text):
                        self.consume(text)
                    case let .data(data):
                        if let text = String(data: data, encoding: .utf8) {
                            self.consume(text)
                        }
                    @unknown default:
                        break
                    }
                    self.receiveNext()
                case .failure:
                    break
                }
            }
        }
    }

    private func retireActiveTask() {
        pingTask?.cancel()
        pingTask = nil
        let finished = task
        task = nil
        activeTaskIdentifier = nil
        finished?.cancel(with: .normalClosure, reason: nil)
        session?.invalidateAndCancel()
        session = nil
    }

    private func tearDown() {
        connectInFlight = false
        reconnectTask?.cancel()
        reconnectTask = nil
        for task in replayTasks.values {
            task.cancel()
        }
        replayTasks = [:]
        for task in clearReplayTasks.values {
            task.cancel()
        }
        clearReplayTasks = [:]
        retireActiveTask()
    }
}

private final class SpiritChatSocketDelegate: NSObject, URLSessionWebSocketDelegate, @unchecked Sendable {
    weak var owner: SpiritChatConnection?

    func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didOpenWithProtocol protocol: String?
    ) {
        let taskIdentifier = webSocketTask.taskIdentifier
        Task { @MainActor in
            self.owner?.noteOpen(taskIdentifier: taskIdentifier)
        }
    }

    func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didCloseWith closeCode: URLSessionWebSocketTask.CloseCode,
        reason: Data?
    ) {
        let code = closeCode.rawValue
        let taskIdentifier = webSocketTask.taskIdentifier
        Task { @MainActor in
            self.owner?.noteClose(code: code, taskIdentifier: taskIdentifier)
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        let status = (task.response as? HTTPURLResponse)?.statusCode
        let taskIdentifier = task.taskIdentifier
        let failed = error != nil
        Task { @MainActor in
            self.owner?.noteComplete(status: status, failed: failed, taskIdentifier: taskIdentifier)
        }
    }
}
