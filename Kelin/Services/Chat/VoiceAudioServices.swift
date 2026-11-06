import AVFoundation
import Foundation
#if canImport(UIKit)
import UIKit
#endif

@MainActor
final class VoiceRecorder {
    private var recorder: AVAudioRecorder?
    private var fileURL: URL?

    func start() throws {
        cancel()
        VoiceTempCleanup.purgeOrphans()
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.defaultToSpeaker])
        try session.setActive(true, options: [])

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(VoiceTempCleanup.filePrefix)\(UUID().uuidString.lowercased()).m4a")
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 16_000,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
        ]
        let recorder = try AVAudioRecorder(url: url, settings: settings)
        VoiceTempCleanup.applyFileProtection(at: url)
        guard recorder.record() else {
            throw AppError.invalidInput(craftFieldKey: nil)
        }
        self.recorder = recorder
        fileURL = url
    }

    func stop() throws -> VoiceClip {
        let duration = recorder?.currentTime ?? 0
        recorder?.stop()
        defer { deleteTemporaryFile() }
        guard let fileURL else {
            throw AppError.invalidInput(craftFieldKey: nil)
        }
        let data = try Data(contentsOf: fileURL)
        return VoiceClip(data: data, mimeType: "audio/mp4", duration: duration)
    }

    func cancel() {
        recorder?.stop()
        deleteTemporaryFile()
    }

    private func deleteTemporaryFile() {
        if let fileURL {
            try? FileManager.default.removeItem(at: fileURL)
        }
        fileURL = nil
        recorder = nil
    }
}

@MainActor
final class TTSPlayer: NSObject, AVAudioPlayerDelegate {
    private var player: AVAudioPlayer?
    private var fileURL: URL?
    private var onFailed: (@MainActor () -> Void)?
    private var onFinished: (@MainActor () -> Void)?
    private var didReportFailure = false

    var isPlaying: Bool {
        player?.isPlaying == true
    }

    func play(
        url: URL,
        onFailed: (@MainActor () -> Void)? = nil,
        onFinished: (@MainActor () -> Void)? = nil
    ) async {
        stop()
        didReportFailure = false
        self.onFailed = onFailed
        self.onFinished = onFinished
        activatePlaybackSession()
        KelinLog.api.info(
            "tts_play scheme=\(url.scheme ?? "-") host=\(url.host ?? "-") port=\(url.port.map(String.init) ?? "-")"
        )

        do {
            let localURL = try await download(url)
            let audio = try AVAudioPlayer(contentsOf: localURL)
            audio.delegate = self
            audio.volume = 1
            guard audio.prepareToPlay(), audio.play() else {
                reportFailure()
                return
            }
            fileURL = localURL
            player = audio
        } catch {
            KelinLog.api.error("tts_play_failed error_code=PLAYBACK")
            reportFailure()
        }
    }

    func stop() {
        player?.delegate = nil
        player?.stop()
        player = nil
        if let fileURL {
            try? FileManager.default.removeItem(at: fileURL)
        }
        fileURL = nil
        onFailed = nil
        onFinished = nil
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor [weak self] in
            self?.handleFinished()
        }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        Task { @MainActor [weak self] in
            self?.reportFailure()
        }
    }

    private func handleFinished() {
        let finished = onFinished
        stop()
        finished?()
    }

    private func activatePlaybackSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.defaultToSpeaker, .duckOthers])
        try? session.setActive(true, options: [])
        try? session.overrideOutputAudioPort(.speaker)
    }

    private func download(_ url: URL) async throws -> URL {
        let (data, response) = try await URLSession.shared.data(from: url)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200...299).contains(status), !data.isEmpty else {
            KelinLog.api.error("tts_play_failed error_code=HTTP_\(status)")
            throw AppError.notFound
        }
        let local = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(VoiceTempCleanup.ttsPrefix)\(UUID().uuidString.lowercased()).m4a")
        try data.write(to: local, options: .atomic)
        VoiceTempCleanup.applyFileProtection(at: local)
        return local
    }

    private func reportFailure() {
        guard !didReportFailure else { return }
        didReportFailure = true
        let failed = onFailed
        stop()
        failed?()
    }
}

enum MicrophonePermission {
    static func request() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    static var isGranted: Bool {
        AVAudioApplication.shared.recordPermission == .granted
    }

    static var isDenied: Bool {
        AVAudioApplication.shared.recordPermission == .denied
    }
}

enum VoiceTempCleanup {
    static let filePrefix = "kelin-asr-"
    static let ttsPrefix = "kelin-tts-"

    static func purgeOrphans(in directory: URL = FileManager.default.temporaryDirectory) {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil
        )) ?? []
        for url in files {
            let name = url.lastPathComponent
            if name.hasPrefix(filePrefix) || name.hasPrefix(ttsPrefix) {
                try? FileManager.default.removeItem(at: url)
            }
        }
    }

    static func applyFileProtection(at url: URL) {
        try? FileManager.default.setAttributes(
            [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
            ofItemAtPath: url.path
        )
    }
}

enum AudioSessionRules {
    enum Event: Equatable, Sendable {
        case cancelVoiceAndTTS
    }

    static func event(fromUserInfo userInfo: [AnyHashable: Any]?) -> Event? {
        guard let raw = userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: raw),
              type == .began
        else {
            return nil
        }
        return .cancelVoiceAndTTS
    }
}

@MainActor
final class AudioSessionCoordinator {
    var onInterrupt: (() -> Void)?
    private var observers: [NSObjectProtocol] = []

    func start() {
        stop()
        let center = NotificationCenter.default
        let session = AVAudioSession.sharedInstance()
        observers.append(
            center.addObserver(
                forName: AVAudioSession.interruptionNotification,
                object: session,
                queue: .main
            ) { [weak self] notification in
                guard AudioSessionRules.event(fromUserInfo: notification.userInfo) == .cancelVoiceAndTTS else {
                    return
                }
                Task { @MainActor in
                    self?.onInterrupt?()
                }
            }
        )
    }

    func stop() {
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()
    }

    func deactivate() {
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }
}

enum VoiceHaptics {
    @MainActor
    static func light() {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
    }
}
