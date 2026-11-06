import AVFoundation
import PhotosUI
import SwiftUI
import UIKit

struct ReplyCardView: View {
    @Bindable var viewModel: SocialViewModel
    let recipientName: String
    let recipientStage: String?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var photoItem: PhotosPickerItem?
    @State private var recorder: AVAudioRecorder?
    @State private var player: AVAudioPlayer?
    @State private var isRecording = false
    @State private var isPlaying = false
    @State private var waveHeights = ReplyCardView.restingWave
    @State private var packPhase = ReplyPackPhase.ready
    @State private var voiceMessage: String?
    @State private var recordingWatch: Task<Void, Never>?
    @State private var playbackWatch: Task<Void, Never>?
    @State private var packWatch: Task<Void, Never>?

    private let noteLimit = 200

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: KelinSpacing.section) {
                    recipientCard
                    VStack(spacing: KelinSpacing.compact) {
                        noteRow
                        voiceRow
                        tokenRow
                    }
                    ruleNote
                    submitBlock
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, KelinSpacing.section)
                .padding(.bottom, KelinSpacing.largeSection)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
        .background(KelinColor.backgroundBase.ignoresSafeArea())
        .kelinConstrainedContentWidth()
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .onDisappear {
            stopAudio()
            packWatch?.cancel()
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), !data.isEmpty {
                    viewModel.replyPhotoData = data
                }
            }
        }
    }

    private var header: some View {
        ZStack {
            Text("Reply Card")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)

            HStack {
                Button(action: { dismiss() }) {
                    HStack(spacing: 2) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                        Text(String(localized: "留言"))
                            .font(.system(size: 15))
                    }
                    .foregroundStyle(KelinColor.textSecondary)
                    .frame(minHeight: KelinSize.minimumTouchTarget, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "返回来访留言"))

                Spacer(minLength: 0)

                Button(action: viewModel.clearReplyNote) {
                    Text(String(localized: "清空"))
                        .font(.system(size: 15))
                        .foregroundStyle(KelinColor.textSecondary)
                        .frame(minWidth: KelinSize.minimumTouchTarget, minHeight: KelinSize.minimumTouchTarget)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "清空回赠"))
            }
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: 56)
    }

    private var recipientCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack(alignment: .bottomTrailing) {
                    Image(systemName: "aqi.medium")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(KelinColor.primaryTint)
                        .frame(width: 36, height: 36)
                        .background(
                            LinearGradient(
                                colors: [
                                    KelinColor.accent.opacity(0.25),
                                    KelinColor.accentCold.opacity(0.35),
                                    KelinColor.accentSurface,
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(Circle())
                        .padding(6)
                        .background(KelinColor.surfaceSecondary)
                        .clipShape(Circle())

                    Circle()
                        .fill(KelinColor.accentWarm)
                        .frame(width: 10, height: 10)
                        .overlay {
                            Circle().stroke(KelinColor.surfacePrimary, lineWidth: 2)
                        }
                }
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(String(localized: "回赠给"))
                            .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                        Text("「\(recipientName)」")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(KelinColor.textPrimary)
                            .lineLimit(1)
                    }
                    HStack(spacing: 6) {
                        if let recipientStage, !recipientStage.isEmpty {
                            Text(recipientStage)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(KelinColor.accentCold)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(KelinColor.surfaceSecondary)
                                .clipShape(Capsule())
                        }
                        Text(String(localized: "· 静默来访中"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(KelinColor.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "envelope")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(KelinColor.accent)
                    .frame(width: 32, height: 32)
                    .background(KelinColor.surfaceSecondary.opacity(0.7))
                    .clipShape(Circle())
                    .accessibilityHidden(true)
            }

            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.accent.opacity(0.85))
                    .padding(.top, 2)
                Text(String(localized: "它下次出门游弋时，会把这张回赠的卡捎回去。"))
                    .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var noteRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField(String(localized: "回复短名，可空"), text: $viewModel.replyTitleText)
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.textPrimary)
                .onChange(of: viewModel.replyTitleText) { _, newValue in
                    if newValue.count > 12 {
                        viewModel.replyTitleText = String(newValue.prefix(12))
                    }
                }

            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(KelinColor.accent)
                    Text(String(localized: "写句轻语"))
                        .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                }
                Spacer()
                Text("\(viewModel.replyNote.count)/\(noteLimit)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
            }

            ZStack(alignment: .topLeading) {
                if viewModel.replyNote.isEmpty {
                    Text(String(localized: "写一句回给它的话..."))
                        .font(.system(size: 15))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.5))
                        .padding(.top, 8)
                        .padding(.leading, 4)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $viewModel.replyNote)
                    .font(.system(size: 15))
                    .foregroundStyle(KelinColor.textPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 72)
                    .onChange(of: viewModel.replyNote) { _, newValue in
                        if newValue.count > noteLimit {
                            viewModel.replyNote = String(newValue.prefix(noteLimit))
                        }
                    }
            }
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var voiceRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "mic")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(KelinColor.accent)
                    Text(String(localized: "心意微声"))
                        .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                }
                Spacer()
                if viewModel.replyVoiceURL != nil {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(KelinColor.success)
                            .frame(width: 6, height: 6)
                        Text(String(localized: "已附耳语"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(KelinColor.success)
                    }
                }
            }

            HStack(spacing: 10) {
                Button(action: toggleVoice) {
                    Image(systemName: voiceSymbol)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(KelinColor.textPrimary)
                        .frame(width: 36, height: 36)
                        .background(KelinColor.accent)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(voiceAccessibilityLabel)

                waveform
                Text(clock(viewModel.replyVoiceDuration))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textPrimary)
                Spacer(minLength: 4)
                Button(action: rerecord) {
                    Text(viewModel.replyVoiceURL == nil ? String(localized: "录一段") : String(localized: "重录"))
                        .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                        .frame(minHeight: KelinSize.minimumTouchTarget)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .frame(height: 56)
            .background(KelinColor.surfaceSecondary)
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))

            HStack(spacing: 4) {
                Image(systemName: "info.circle")
                    .font(.system(size: 12, weight: .medium))
                Text(voiceMessage ?? String(localized: "超过 30 秒在松手时截停并提示已满"))
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
            .padding(.horizontal, 4)
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var waveform: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(Array(waveHeights.enumerated()), id: \.offset) { _, height in
                Capsule()
                    .fill(KelinColor.accent.opacity(viewModel.replyVoiceURL == nil && !isRecording ? 0.35 : 0.9))
                    .frame(width: 3, height: height)
            }
        }
        .frame(height: 24)
        .accessibilityHidden(true)
    }

    private var tokenRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "gift")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(KelinColor.accent)
                    Text(String(localized: "回赠信物"))
                        .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                }
                Spacer()
                Text(viewModel.replyPhotoData == nil ? "0 / 1 件" : "1 / 1 件")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
            }

            if viewModel.replyPhotoData == nil {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    HStack(spacing: 6) {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 16, weight: .medium))
                        Text(String(localized: "添上一片信物或照片"))
                            .font(.system(size: 13))
                    }
                    .foregroundStyle(KelinColor.accent)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 48)
                }
                .buttonStyle(.plain)
            } else if let data = viewModel.replyPhotoData {
                HStack(spacing: 12) {
                    tokenThumbnail(data)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "回赠信物"))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(KelinColor.textPrimary)
                            .lineLimit(1)
                        Text("\(String(localized: "信物.jpg")) · \(byteLabel(data.count))")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(KelinColor.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 0) {
                        PhotosPicker(selection: $photoItem, matching: .images) {
                            Text(String(localized: "更换"))
                                .font(.system(size: 13))
                                .foregroundStyle(KelinColor.accent)
                                .frame(minHeight: KelinSize.minimumTouchTarget)
                        }
                        Button(action: removePhoto) {
                            Text(String(localized: "去掉"))
                                .font(.system(size: 13))
                                .foregroundStyle(KelinColor.danger)
                                .frame(minHeight: KelinSize.minimumTouchTarget)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(10)
                .background(KelinColor.surfaceSecondary)
                .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            }
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private func tokenThumbnail(_ data: Data) -> some View {
        Group {
            if let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                KelinColor.surfacePrimary
            }
        }
        .frame(width: 48, height: 48)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .accessibilityHidden(true)
    }

    private var ruleNote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "hourglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(KelinColor.accentCold)
                .padding(.top, 1)
            Text(String(localized: "发出后可在对方精灵回家前再改一次。如果对方已经启程返程，卡片将直接封存送达。"))
                .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, KelinSpacing.standard)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfaceSecondary.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
    }

    private var submitBlock: some View {
        VStack(spacing: 8) {
            Button(action: packCard) {
                HStack(spacing: 8) {
                    Image(systemName: packPhase.symbol)
                        .font(.system(size: 16, weight: .semibold))
                    Text(packPhase.title)
                        .font(.system(size: 17, weight: .semibold))
                }
                .foregroundStyle(KelinColor.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: KelinSize.primaryButtonHeight)
                .background(packPhase == .packed ? KelinColor.success : KelinColor.accent)
                .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(packPhase != .ready || !viewModel.replyCanSubmit)

            Text(String(localized: "也可在对方精灵回家前再改一次 · 无需负担回礼"))
                .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary.opacity(0.7))
                .multilineTextAlignment(.center)
        }
    }

    private var voiceSymbol: String {
        if isRecording { return "stop.fill" }
        if isPlaying { return "pause.fill" }
        if viewModel.replyVoiceURL == nil { return "mic.fill" }
        return "play.fill"
    }

    private var voiceAccessibilityLabel: String {
        if isRecording { return String(localized: "停止录音") }
        if isPlaying { return String(localized: "暂停耳语") }
        if viewModel.replyVoiceURL == nil { return String(localized: "开始录音") }
        return String(localized: "播放耳语")
    }

    private func toggleVoice() {
        if isRecording {
            finishRecording(capped: false)
            return
        }
        if isPlaying {
            player?.pause()
            isPlaying = false
            playbackWatch?.cancel()
            waveHeights = Self.restingWave
            return
        }
        if viewModel.replyVoiceURL == nil {
            beginRecording()
        } else {
            beginPlayback()
        }
    }

    private func rerecord() {
        stopAudio()
        viewModel.removeReplyVoice()
        voiceMessage = nil
        waveHeights = Self.restingWave
        beginRecording()
    }

    private func beginRecording() {
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            Task { @MainActor in
                guard granted else {
                    voiceMessage = String(localized: "需要麦克风才能留下耳语")
                    return
                }
                startRecorder()
            }
        }
    }

    private func startRecorder() {
        stopAudio()
        viewModel.removeReplyVoice()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("kelin-reply-voice.m4a")
        try? FileManager.default.removeItem(at: url)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.defaultToSpeaker])
            try session.setActive(true)
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44_100,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue,
            ]
            let recorder = try AVAudioRecorder(url: url, settings: settings)
            recorder.prepareToRecord()
            guard recorder.record() else {
                voiceMessage = String(localized: "这次没有录上")
                return
            }
            self.recorder = recorder
            isRecording = true
            voiceMessage = nil
            viewModel.replyVoiceCapped = false
            watchRecording()
        } catch {
            voiceMessage = String(localized: "这次没有录上")
        }
    }

    private func watchRecording() {
        recordingWatch?.cancel()
        recordingWatch = Task { @MainActor in
            while !Task.isCancelled, let recorder, recorder.isRecording {
                viewModel.replyVoiceDuration = recorder.currentTime
                bumpWave()
                if recorder.currentTime >= 30 {
                    finishRecording(capped: true)
                    break
                }
                try? await Task.sleep(for: .milliseconds(120))
            }
        }
    }

    private func finishRecording(capped: Bool) {
        recordingWatch?.cancel()
        let duration = recorder?.currentTime ?? viewModel.replyVoiceDuration
        let url = recorder?.url
        recorder?.stop()
        recorder = nil
        isRecording = false
        waveHeights = Self.restingWave
        guard let url, duration > 0.3 else {
            viewModel.removeReplyVoice()
            voiceMessage = String(localized: "再留久一点")
            return
        }
        viewModel.replyVoiceURL = url
        viewModel.replyVoiceDuration = min(duration, 30)
        viewModel.replyVoiceCapped = capped
        if capped {
            voiceMessage = String(localized: "已满 30 秒，松手时已截停")
        }
    }

    private func beginPlayback() {
        guard let url = viewModel.replyVoiceURL else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio)
            try session.setActive(true)
            let player = try AVAudioPlayer(contentsOf: url)
            player.prepareToPlay()
            player.play()
            self.player = player
            isPlaying = true
            playbackWatch?.cancel()
            playbackWatch = Task { @MainActor in
                while !Task.isCancelled, let player = self.player, player.isPlaying {
                    bumpWave()
                    try? await Task.sleep(for: .milliseconds(120))
                }
                isPlaying = false
                waveHeights = Self.restingWave
            }
        } catch {
            voiceMessage = String(localized: "这段耳语打不开")
        }
    }

    private func stopAudio() {
        recordingWatch?.cancel()
        playbackWatch?.cancel()
        if isRecording {
            recorder?.stop()
            recorder = nil
            isRecording = false
        }
        player?.stop()
        player = nil
        isPlaying = false
    }

    private func bumpWave() {
        guard !reduceMotion else { return }
        waveHeights = waveHeights.map { _ in CGFloat(Int.random(in: 6...24)) }
    }

    private func removePhoto() {
        photoItem = nil
        viewModel.removeReplyPhoto()
    }

    private func packCard() {
        guard packPhase == .ready, viewModel.replyCanSubmit else { return }
        stopAudio()
        packPhase = .packing
        let voiceData = viewModel.replyVoiceURL.flatMap { try? Data(contentsOf: $0) }
        let imageJPEG = viewModel.replyPhotoData.flatMap(Self.jpegData)
        packWatch = Task { @MainActor in
            let saved = await viewModel.saveReply(voiceData: voiceData, imageJPEG: imageJPEG)
            guard !Task.isCancelled else { return }
            guard saved else {
                packPhase = .ready
                return
            }
            packPhase = .packed
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            dismiss()
        }
    }

    private static func jpegData(from data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return data }
        let longest = max(image.size.width, image.size.height)
        let scale = longest > 2048 ? 2048 / longest : 1
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        let rendered = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return rendered.jpegData(compressionQuality: 0.82) ?? data
    }

    private func clock(_ time: TimeInterval) -> String {
        let total = max(0, Int(time.rounded(.down)))
        return "\(total / 60):\(String(format: "%02d", total % 60))"
    }

    private func byteLabel(_ count: Int) -> String {
        if count >= 1_048_576 {
            return String(format: "%.1fMB", Double(count) / 1_048_576)
        }
        return String(format: "%.0fKB", max(Double(count) / 1024, 1))
    }

    private static let restingWave: [CGFloat] = [12, 20, 8, 24, 16, 12, 20, 8, 16, 6, 14]
}

struct VisitDetailSheet: View {
    let detail: VisitCardDetail

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(detail.row.peer.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
                if let body = detail.row.body, !body.isEmpty {
                    Text(body)
                        .kelinTypography(KelinTypography.body)
                }
                if let reply = detail.reply {
                    Text(VisitCardTime.replyShortName(title: detail.row.replyTitle, body: reply.body))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(KelinColor.accent)
                    if let body = reply.body, !body.isEmpty {
                        Text(body)
                            .kelinTypography(KelinTypography.body)
                    }
                }
            }
            .padding(KelinSpacing.pageHorizontal)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .kelinScreenBackground()
    }
}

private enum ReplyPackPhase: Equatable {
    case ready
    case packing
    case packed

    var title: String {
        switch self {
        case .ready:
            String(localized: "让它带回去")
        case .packing:
            String(localized: "正在封存信笺...")
        case .packed:
            String(localized: "已交付游弋精灵")
        }
    }

    var symbol: String {
        switch self {
        case .ready:
            "paperplane.fill"
        case .packing:
            "arrow.triangle.2.circlepath"
        case .packed:
            "checkmark"
        }
    }
}
