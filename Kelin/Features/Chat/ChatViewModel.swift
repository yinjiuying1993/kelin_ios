import Foundation
#if canImport(UIKit)
import UIKit
#endif

@MainActor
@Observable
final class ChatViewModel {
    private(set) var messages: [ChatMessage] = []
    private(set) var generationState: ChatGenerationState = .idle
    private(set) var usesStubProvider = false
    private(set) var composerMode: ChatComposerMode = .text
    private(set) var voicePhase: VoiceComposerPhase = .idle
    private(set) var voiceStatusMessage: String?
    private(set) var isTTSPlaying = false
    private(set) var playingSpeechMessageID: UUID?
    private(set) var speechAudioByMessageID: [UUID: ChatInlineSpeechAudio] = [:]
    private(set) var showsMicrophonePermissionPrompt = false
    private(set) var isVoiceQuotaBlocked = false
    private(set) var isTTSQuotaBlocked = false
    private(set) var ttsQuotaText: String?
    private(set) var presence: SpiritStatus = .home
    private(set) var sessionOverlay = ChatSessionOverlay.empty
    var draftText = ""
    private(set) var sendFailureMessage: String?

    var snapshotVersion: Int {
        snapshotVersionSource?.snapshotVersion ?? 0
    }

    var blocksChatChrome: Bool {
        VoiceComposerPresentation.blocksChrome(voicePhase)
    }

    var canSubmit: Bool {
        ChatOutboundRules.canAcceptSubmission(messages: messages)
    }

    var isGenerating: Bool {
        if case .generating = generationState {
            return true
        }
        return false
    }

    var queueIsFull: Bool {
        !canSubmit && messages.contains { message in
            message.role == .user && (message.status == .queued || message.status == .sending)
        }
    }

    private(set) var hiddenMemoryIDs: Set<UUID> = []
    private var sessionHiddenMemoryIDs: Set<UUID> = []

    var timelineItems: [ChatTimelineItem] {
        ChatTimelineRules.timelineItems(
            from: MemoryCitationRules.strippingHidden(
                from: messages,
                hiddenMemoryIDs: hiddenMemoryIDs.union(sessionHiddenMemoryIDs)
            ),
            now: now()
        )
    }

    func applyPresence(_ status: SpiritStatus) {
        presence = status
        if ChatPresenceRules.allowsNormalChat(status) {
            scheduleSendPump()
        }
    }

    func applyQuotas(_ quotas: [QuotaEntry]) {
        ttsQuotaText = QuotaPresentation.text(for: .tts, from: quotas)
        isTTSQuotaBlocked = VoiceRules.isTTSQuotaExhausted(quotas)
    }

    func applyUnavailableMemories(_ ids: Set<UUID>) {
        let restored = sessionHiddenMemoryIDs.subtracting(ids)
        sessionHiddenMemoryIDs = ids
        hiddenMemoryIDs.subtract(restored)
    }

    private let chatService: any ChatServiceProtocol
    private let speechService: (any SpeechServiceProtocol)?
    private let messagesService: (any MessagesServiceProtocol)?
    private let historyCache: ChatHistoryCache
    private let localStore: LocalStore
    private let syncCoordinator: SyncCoordinator?
    private let accountUserID: UUID
    private let makeContext: () -> ChatSendContext
    private let snapshotVersionSource: (any SnapshotVersionReading)?
    private let onPatch: ((SessionPatch) -> Void)?
    private let now: () -> Date
    private let recorder = VoiceRecorder()
    private let player = TTSPlayer()
    private let audioSession = AudioSessionCoordinator()
    private var currentTranscribeClientID: UUID?
    private var synthesizeClientIDs: [UUID: UUID] = [:]
    private var lastWillCancel = false
    private var transcribeTask: Task<Void, Never>?
    private var voiceHoldGeneration = 0
    private var startedHoldGeneration: Int?
    private var ttsPlaybackRetryUsed = false

    private var sendPumpTask: Task<Void, Never>?
    private var overlayForClientID: [UUID: ChatSessionOverlay] = [:]
    private var nextCursor: String?
    private var historySnapshotAt: Date?

    init(
        chatService: any ChatServiceProtocol,
        historyCache: ChatHistoryCache,
        localStore: LocalStore,
        accountUserID: UUID,
        speechService: (any SpeechServiceProtocol)? = nil,
        messagesService: (any MessagesServiceProtocol)? = nil,
        syncCoordinator: SyncCoordinator? = nil,
        makeContext: @escaping () -> ChatSendContext = { ChatSendContext.make(weather: nil) },
        snapshotVersionSource: (any SnapshotVersionReading)? = nil,
        onPatch: ((SessionPatch) -> Void)? = nil,
        isAutoTTSEnabled: @escaping () -> Bool = { false },
        now: @escaping () -> Date = Date.init
    ) {
        self.chatService = chatService
        self.speechService = speechService
        self.messagesService = messagesService
        self.historyCache = historyCache
        self.localStore = localStore
        self.syncCoordinator = syncCoordinator
        self.accountUserID = accountUserID
        self.makeContext = makeContext
        self.snapshotVersionSource = snapshotVersionSource
        self.onPatch = onPatch
        self.now = now
        _ = isAutoTTSEnabled
        audioSession.onInterrupt = { [weak self] in
            self?.handleAudioInterruption()
        }
        audioSession.start()
    }

    func restore() async throws {
        await refreshHiddenMemoryIDs()
        let cached = try await historyCache.loadCachedMessages(accountUserID: accountUserID)
        messages = ChatOutboundRules.normalizeInterruptedOutbound(cached)
        if messages != cached {
            try await historyCache.persistMessages(messages, accountUserID: accountUserID)
        }
        await refreshHistoryFromServer()
        scheduleSendPump()
    }

    func submitDraft() async throws {
        try await submit(text: draftText, source: .text)
        draftText = ""
    }

    func submit(text: String, source: ChatMessage.Source = .text) async throws {
        let content = try ChatOutboundRules.validateContent(text)
        guard canSubmit, ChatPresenceRules.allowsNormalChat(presence) else {
            throw AppError.invalidInput(craftFieldKey: nil)
        }

        let clientMessageID = UUID()
        let ridingOverlay = sessionOverlay
        sessionOverlay = ChatOverlayRules.applying(content, to: sessionOverlay)
        overlayForClientID[clientMessageID] = ridingOverlay
        let createdAt = now()
        let outbound = ChatOutboundRules.makeOutboundUserMessage(
            clientMessageID: clientMessageID,
            content: content,
            createdAt: createdAt,
            source: source
        )

        messages = ChatHistoryRules.presentableMessages(from: messages + [outbound])
        try await historyCache.persistMessages(messages, accountUserID: accountUserID)
        scheduleSendPump()
    }

    func retry(clientMessageID: UUID) async throws {
        guard let index = messages.firstIndex(where: { $0.clientID == clientMessageID && $0.role == .user }) else {
            throw AppError.notFound
        }

        let current = messages[index]
        guard current.status == .failed else {
            throw AppError.invalidInput(craftFieldKey: nil)
        }

        messages[index] = current.with(status: .queued)
        messages = ChatHistoryRules.presentableMessages(from: messages)
        try await historyCache.persistMessages(messages, accountUserID: accountUserID)
        scheduleSendPump()
    }

    func cancelQueued(clientMessageID: UUID) async throws {
        guard let message = messages.first(where: { $0.clientID == clientMessageID && $0.role == .user }) else {
            throw AppError.notFound
        }
        guard message.status == .queued else {
            throw AppError.invalidInput(craftFieldKey: nil)
        }

        messages.removeAll { $0.clientID == clientMessageID && $0.role == .user }
        messages = ChatHistoryRules.presentableMessages(from: messages)
        try await historyCache.persistMessages(messages, accountUserID: accountUserID)
        try await localStore.deletePendingOperation(id: message.id, accountUserID: accountUserID)
    }

    func setComposerMode(_ mode: ChatComposerMode) {
        guard !voicePhase.isRecording else { return }
        if mode == .voice, isVoiceQuotaBlocked {
            voiceStatusMessage = ErrorCopy.ttsQuotaExceeded
            return
        }
        composerMode = mode
        showsMicrophonePermissionPrompt = false
        if voicePhase.isProcessing {
            return
        }
        if voiceStatusMessage == String(localized: "按住说话，松开发送") {
            voiceStatusMessage = nil
        }
    }

    func markVoiceHoldStarted() {
        startedHoldGeneration = voiceHoldGeneration
    }

    func handleVoiceTap() {
        voiceHoldGeneration += 1
        recorder.cancel()
        currentTranscribeClientID = nil
        lastWillCancel = false
        voicePhase = .idle
        voiceStatusMessage = String(localized: "按住说话，松开发送")
    }

    func cancelVoiceProcessing() {
        invalidateVoiceHold()
        transcribeTask?.cancel()
        transcribeTask = nil
        recorder.cancel()
        currentTranscribeClientID = nil
        lastWillCancel = false
        voicePhase = .idle
        voiceStatusMessage = nil
    }

    func dismissMicrophonePermissionPrompt() {
        showsMicrophonePermissionPrompt = false
    }

    func openSystemSettings() {
        #if canImport(UIKit)
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
        #endif
    }

    func beginVoiceHold() async {
        guard speechService != nil else { return }
        guard !voicePhase.isRecording, !voicePhase.isProcessing else { return }

        if isVoiceQuotaBlocked {
            composerMode = .text
            voiceStatusMessage = ErrorCopy.ttsQuotaExceeded
            return
        }

        guard let generation = startedHoldGeneration else { return }
        player.stop()
        isTTSPlaying = false
        voiceStatusMessage = nil
        showsMicrophonePermissionPrompt = false

        if MicrophonePermission.isDenied {
            voicePhase = .idle
            showsMicrophonePermissionPrompt = true
            return
        }

        if !MicrophonePermission.isGranted {
            voicePhase = .requestingPermission
            let granted = await MicrophonePermission.request()
            guard granted else {
                if generation == voiceHoldGeneration {
                    voicePhase = .idle
                    showsMicrophonePermissionPrompt = true
                }
                return
            }
        }

        guard generation == voiceHoldGeneration else { return }

        do {
            try recorder.start()
            currentTranscribeClientID = UUID()
            lastWillCancel = false
            voicePhase = .recording(duration: 0, willCancel: false)
            VoiceHaptics.light()
        } catch {
            recorder.cancel()
            voicePhase = .idle
            voiceStatusMessage = ErrorCopy.app(.invalidInput(craftFieldKey: nil)).message
        }
    }

    func updateVoiceHold(verticalTranslation: CGFloat, duration: TimeInterval) {
        guard case .recording = voicePhase else { return }
        let willCancel = VoiceRules.willCancel(verticalTranslation: verticalTranslation)
        if willCancel != lastWillCancel {
            VoiceHaptics.light()
            lastWillCancel = willCancel
        }
        voicePhase = .recording(duration: duration, willCancel: willCancel)
        if VoiceRules.shouldAutoSend(duration: duration) {
            Task { await finishVoiceHold(cancelled: false, duration: duration) }
        }
    }

    func finishVoiceHold(cancelled: Bool, duration: TimeInterval) async {
        guard case .recording = voicePhase else { return }
        invalidateVoiceHold()
        lastWillCancel = false

        if cancelled || VoiceRules.shouldDiscard(duration: duration) {
            recorder.cancel()
            currentTranscribeClientID = nil
            voicePhase = .idle
            voiceStatusMessage = cancelled ? nil : ErrorCopy.recordingTooShort
            return
        }

        await transcribeAndEnqueue()
    }

    func toggleTTS() async {
        if isTTSPlaying {
            stopTTS()
            return
        }
        guard !isTTSQuotaBlocked else { return }

        guard let speechService else { return }
        guard let message = messages.last(where: { $0.role == .spirit && $0.status == .generated }) else {
            voiceStatusMessage = ErrorCopy.app(.notFound).message
            return
        }

        recorder.cancel()
        if case .recording = voicePhase {
            currentTranscribeClientID = nil
            voicePhase = .idle
        }

        await playSpeech(for: message.id)
    }

    func stopTTS() {
        player.stop()
        isTTSPlaying = false
        playingSpeechMessageID = nil
    }

    func showsSpeechBar(for message: ChatMessage) -> Bool {
        message.role == .spirit && message.status == .generated && message.speechDurationMs != nil
    }

    func isPlayingSpeech(for messageID: UUID) -> Bool {
        isTTSPlaying && playingSpeechMessageID == messageID
    }

    func toggleSpeechBar(messageID: UUID) async {
        if isPlayingSpeech(for: messageID) {
            stopTTS()
            return
        }
        await playSpeech(for: messageID)
    }

    private func playSynthesized(clientID: UUID, messageID: UUID) async {
        guard let speechService else { return }
        do {
            let result = try await speechService.synthesize(clientID: clientID, messageID: messageID)
            KelinLog.api.info("synthesize_ok cache_hit=\(result.cacheHit) duration_ms=\(result.durationMs)")
            onPatch?(result.patch)
            if VoiceRules.isPlaybackExpired(result.expiresAt, now: now()) {
                await retryTTSPlayback(clientID: clientID, messageID: messageID)
                return
            }
            speechAudioByMessageID[messageID] = ChatInlineSpeechAudio(
                audioURL: result.audioURL,
                playbackURL: result.playbackURL,
                mime: result.mime,
                durationMs: result.durationMs,
                expiresAt: result.expiresAt,
                cacheHit: result.cacheHit
            )
            await persistSpeechDurationIfNeeded(messageID: messageID, durationMs: result.durationMs)
            playingSpeechMessageID = messageID
            isTTSPlaying = true
            voiceStatusMessage = nil
            await player.play(
                url: result.playbackURL,
                onFailed: { [weak self] in
                    Task { await self?.retryTTSPlayback(clientID: clientID, messageID: messageID) }
                },
                onFinished: { [weak self] in
                    self?.stopTTS()
                }
            )
        } catch let error as AppError {
            isTTSPlaying = false
            voiceStatusMessage = ErrorCopy.app(error).message
        } catch {
            isTTSPlaying = false
            voiceStatusMessage = ErrorCopy.app(.unknown(requestID: "")).message
        }
    }

    private func retryTTSPlayback(messageID: UUID) async {
        let clientID = synthesizeClientIDs[messageID] ?? UUID()
        synthesizeClientIDs[messageID] = clientID
        await retryTTSPlayback(clientID: clientID, messageID: messageID)
    }

    private func retryTTSPlayback(clientID: UUID, messageID: UUID) async {
        guard !ttsPlaybackRetryUsed else {
            stopTTS()
            voiceStatusMessage = ErrorCopy.app(.notFound).message
            return
        }
        ttsPlaybackRetryUsed = true
        await playSynthesized(clientID: clientID, messageID: messageID)
    }

    func handleAudioInterruption() {
        handleSceneBackground()
    }

    func handleSceneBackground() {
        let shouldClearStatus = voicePhase.isRecording || voicePhase.isProcessing
        transcribeTask?.cancel()
        transcribeTask = nil
        recorder.cancel()
        stopTTS()
        VoiceTempCleanup.purgeOrphans()
        audioSession.deactivate()
        currentTranscribeClientID = nil
        lastWillCancel = false
        invalidateVoiceHold()
        voicePhase = .idle
        if shouldClearStatus {
            voiceStatusMessage = nil
        }
    }

    private func invalidateVoiceHold() {
        voiceHoldGeneration += 1
        startedHoldGeneration = nil
    }

    private func transcribeAndEnqueue() async {
        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            await self.performTranscribe()
        }
        transcribeTask = task
        await task.value
        if transcribeTask == task {
            transcribeTask = nil
        }
    }

    private func performTranscribe() async {
        guard let speechService else {
            recorder.cancel()
            voicePhase = .idle
            return
        }

        let clientID = currentTranscribeClientID ?? UUID()
        currentTranscribeClientID = clientID
        voicePhase = .uploading
        voiceStatusMessage = nil

        let clip: VoiceClip
        do {
            clip = try recorder.stop()
        } catch {
            recorder.cancel()
            voicePhase = .idle
            voiceStatusMessage = ErrorCopy.app(.invalidInput(craftFieldKey: nil)).message
            return
        }

        if clip.data.count > VoiceRules.maxAudioBytes {
            voicePhase = .idle
            voiceStatusMessage = ErrorCopy.app(.invalidInput(craftFieldKey: nil)).message
            return
        }

        guard !Task.isCancelled, currentTranscribeClientID == clientID else {
            return
        }

        voicePhase = .transcribing
        do {
            let result = try await speechService.transcribe(clientID: clientID, clip: clip)
            guard !Task.isCancelled, currentTranscribeClientID == clientID else {
                return
            }
            onPatch?(result.patch)
            currentTranscribeClientID = nil
            voicePhase = .idle
            voiceStatusMessage = nil
            let text = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else {
                applyVoiceFailure(.asrEmptyResult)
                return
            }
            guard ChatPresenceRules.allowsNormalChat(presence) else {
                return
            }
            try await submit(text: text, source: .voice)
        } catch is CancellationError {
            guard currentTranscribeClientID == clientID else { return }
            applyVoiceFailure(.cancelled)
        } catch let error as AppError {
            guard currentTranscribeClientID == clientID else { return }
            applyVoiceFailure(error)
        } catch {
            guard currentTranscribeClientID == clientID else { return }
            if Task.isCancelled {
                applyVoiceFailure(.cancelled)
            } else {
                applyVoiceFailure(.unknown(requestID: ""))
            }
        }
    }

    private func applyVoiceFailure(_ error: AppError) {
        voicePhase = .idle
        currentTranscribeClientID = nil
        switch VoiceComposerPresentation.outcome(for: error) {
        case .silent:
            voiceStatusMessage = nil
        case let .status(message):
            voiceStatusMessage = message
        case let .switchToText(message):
            isVoiceQuotaBlocked = true
            composerMode = .text
            voiceStatusMessage = message
        }
    }

    private func scheduleSendPump() {
        guard sendPumpTask == nil else {
            return
        }

        sendPumpTask = Task { @MainActor [weak self] in
            await self?.runSendPump()
        }
    }

    private func runSendPump() async {
        defer { sendPumpTask = nil }

        if ChatOutboundRules.hasInFlight(messages: messages) {
            messages = ChatOutboundRules.normalizeInterruptedOutbound(messages)
            try? await historyCache.persistMessages(messages, accountUserID: accountUserID)
        }

        while !Task.isCancelled {
            guard ChatPresenceRules.allowsNormalChat(presence) else {
                generationState = .idle
                return
            }
            guard let next = ChatOutboundRules.nextSendableMessage(in: messages) else {
                generationState = .idle
                return
            }

            sendFailureMessage = nil
            await markMessage(clientID: next.clientID, status: .sending)
            generationState = .generating(clientMessageID: next.clientID)

            let context = makeContext()
            let payload = ChatSendPayload(
                messageID: next.id,
                clientMessageID: next.clientID,
                content: next.content,
                context: context
            )
            let overlay = overlayForClientID[next.clientID] ?? .empty

            do {
                let result = try await chatService.sendMessage(
                    clientMessageID: next.clientID,
                    content: next.content,
                    context: context,
                    source: next.source,
                    overlay: overlay
                )
                usesStubProvider = result.usesStubProvider
                KelinLog.api.info(
                    "chat_turn request_source=\(next.source.rawValue) generation=\(result.usesStubProvider ? "stub" : "provider") extract=\(result.shouldExtract) speech=\(result.speechAudio == nil ? "absent" : "inline")"
                )
                onPatch?(result.patch)
                await applyTurnResult(result, forClientMessageID: next.clientID)
                await attachSpeechBar(from: result, source: next.source)
            } catch let error as AppError where error == .networkUnavailable {
                await markOfflineQueued(payload: payload, createdAt: next.createdAt)
                generationState = .idle
                return
            } catch is CancellationError {
                await markMessage(clientID: next.clientID, status: .queued)
                generationState = .idle
                return
            } catch {
                await markMessage(clientID: next.clientID, status: .failed)
                let appError = error as? AppError ?? .unknown(requestID: "")
                sendFailureMessage = ErrorCopy.app(appError).message
                generationState = .idle
                continue
            }
        }
    }

    private func attachSpeechBar(from result: ChatTurnResult, source: ChatMessage.Source) async {
        if let audio = result.speechAudio {
            speechAudioByMessageID[result.spiritMessage.id] = audio
            await persistSpeechDurationIfNeeded(
                messageID: result.spiritMessage.id,
                durationMs: audio.durationMs
            )
            return
        }
        if source == .voice, VoiceRules.isTTSQuotaExhausted(result.patch.quotas) {
            voiceStatusMessage = ErrorCopy.ttsQuotaExceeded
        }
    }

    private func persistSpeechDurationIfNeeded(messageID: UUID, durationMs: Int) async {
        guard let index = messages.firstIndex(where: { $0.id == messageID }) else {
            return
        }
        if messages[index].speechDurationMs == durationMs {
            return
        }
        messages[index] = messages[index].with(speechDurationMs: durationMs)
        try? await historyCache.persistMessages(messages, accountUserID: accountUserID)
    }

    private func playSpeech(for messageID: UUID) async {
        if let audio = speechAudioByMessageID[messageID] {
            await playInlineSpeech(audio, spiritMessageID: messageID)
            return
        }
        await playSynthesizedForSpiritMessage(id: messageID)
    }

    private func playInlineSpeech(_ audio: ChatInlineSpeechAudio, spiritMessageID: UUID) async {
        recorder.cancel()
        if case .recording = voicePhase {
            currentTranscribeClientID = nil
            voicePhase = .idle
        }
        if VoiceRules.isPlaybackExpired(audio.expiresAt, now: now()) {
            await playSynthesizedForSpiritMessage(id: spiritMessageID)
            return
        }

        ttsPlaybackRetryUsed = false
        playingSpeechMessageID = spiritMessageID
        isTTSPlaying = true
        voiceStatusMessage = nil
        await player.play(
            url: audio.playbackURL,
            onFailed: { [weak self] in
                Task { await self?.retryTTSPlayback(messageID: spiritMessageID) }
            },
            onFinished: { [weak self] in
                self?.stopTTS()
            }
        )
    }

    private func playSynthesizedForSpiritMessage(id messageID: UUID) async {
        let clientID = synthesizeClientIDs[messageID] ?? UUID()
        synthesizeClientIDs[messageID] = clientID
        ttsPlaybackRetryUsed = false
        await playSynthesized(clientID: clientID, messageID: messageID)
    }

    private func applyTurnResult(_ result: ChatTurnResult, forClientMessageID clientMessageID: UUID) async {
        guard let index = outboundIndex(for: clientMessageID) else {
            return
        }

        let previousID = messages[index].id
        let accepted = messages[index].with(
            id: result.userMessage.id,
            status: .accepted
        )
        messages[index] = accepted
        let reply = ChatHistoryRules.replyFollowing(result.spiritMessage, sent: accepted)
        messages = ChatHistoryRules.presentableMessages(from: messages + [reply])
        generationState = .idle

        do {
            if previousID != accepted.id {
                try await localStore.deleteMessage(id: previousID, accountUserID: accountUserID)
            }
            try await historyCache.persistMessages(messages, accountUserID: accountUserID)
            try await localStore.deletePendingOperation(id: accepted.id, accountUserID: accountUserID)
            try await localStore.deletePendingOperation(id: previousID, accountUserID: accountUserID)
        } catch {
            return
        }
    }

    private func outboundIndex(for clientMessageID: UUID) -> Int? {
        if let sending = messages.firstIndex(where: {
            $0.clientID == clientMessageID && $0.role == .user && ($0.status == .sending || $0.status == .queued)
        }) {
            return sending
        }
        return messages.firstIndex(where: { $0.clientID == clientMessageID && $0.role == .user })
    }

    private func markOfflineQueued(payload: ChatSendPayload, createdAt: Date) async {
        await markMessage(clientID: payload.clientMessageID, status: .queued)

        do {
            let pending = try ChatOutboundRules.makePendingOperation(
                accountUserID: accountUserID,
                payload: payload,
                createdAt: createdAt
            )
            try await localStore.upsertPendingOperation(pending)
            try await syncCoordinator?.enqueue(pending)
        } catch {
            return
        }
    }

    private func refreshHistoryFromServer() async {
        guard let messagesService else {
            return
        }

        do {
            let page = try await messagesService.fetchMessages(cursor: nil, limit: 30)
            await applyRemotePage(page)
        } catch let error as AppError {
            KelinLog.api.error("messages_refresh_failed error_code=\(error.diagnosticCode)")
        } catch {
            KelinLog.api.error("messages_refresh_failed error_code=UNKNOWN")
        }
    }

    private func applyRemotePage(_ page: MessagesPage) async {
        nextCursor = page.nextCursor
        historySnapshotAt = page.snapshotAt
        messages = historyCache.mergeRemotePage(into: messages, page: page)
        try? await historyCache.persistMessages(messages, accountUserID: accountUserID)
        await refreshHiddenMemoryIDs()
    }

    func refreshHiddenMemoryIDs() async {
        do {
            let active = try await localStore.fetchActiveMemories(accountUserID: accountUserID)
            let tombstoned = try await localStore.fetchTombstonedMemories(accountUserID: accountUserID)
            let summaries = active.compactMap { try? MemoryCodec.decode($0.payloadData) }
            hiddenMemoryIDs = MemoryCacheRules.hiddenIDs(
                active: summaries,
                tombstones: tombstoned.map { MemoryTombstone(id: $0.id, deletedAt: $0.updatedAt) }
            ).union(Set(tombstoned.map(\.id)))
        } catch {
            return
        }
    }

    private func markMessage(clientID: UUID, status: ChatMessage.Status) async {
        guard let index = messages.firstIndex(where: { $0.clientID == clientID && $0.role == .user }) else {
            return
        }

        messages[index] = messages[index].with(status: status)
        messages = ChatHistoryRules.presentableMessages(from: messages)

        do {
            try await historyCache.persistMessages(messages, accountUserID: accountUserID)
        } catch {
            return
        }
    }
}
