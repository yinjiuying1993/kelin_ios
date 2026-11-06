import AVFoundation
import PhotosUI
import SwiftUI
import UIKit

struct LetterCardView: View {
    @Bindable var viewModel: SocialViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var photoItem: PhotosPickerItem?
    @State private var recorder: AVAudioRecorder?
    @State private var player: AVAudioPlayer?
    @State private var isRecording = false
    @State private var isPlaying = false
    @State private var waveHeights = LetterCardView.restingWave
    @State private var packPhase = LetterPackPhase.ready
    @State private var voiceMessage: String?
    @State private var recordingWatch: Task<Void, Never>?
    @State private var playbackWatch: Task<Void, Never>?
    @State private var packWatch: Task<Void, Never>?
    @FocusState private var focusedField: LetterCardField?

    private let noteLimit = 200

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: KelinSpacing.standard) {
                    banner
                        .onTapGesture(perform: dismissKeyboard)
                    noteCard
                    voiceCard
                    photoCard
                    ruleCard
                        .onTapGesture(perform: dismissKeyboard)
                    submitBlock
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, KelinSpacing.small)
                .padding(.bottom, KelinSpacing.section)
                .frame(maxWidth: .infinity, alignment: .top)
                .background {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture(perform: dismissKeyboard)
                }
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
        .background {
            pageBackground
                .contentShape(Rectangle())
                .onTapGesture(perform: dismissKeyboard)
        }
        .kelinConstrainedContentWidth()
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .task { await viewModel.loadPreparedCard() }
        .onDisappear {
            stopAudio()
            packWatch?.cancel()
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), !data.isEmpty {
                    viewModel.letterPhotoData = data
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: KelinSpacing.small) {
            Button(action: { dismiss() }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(KelinColor.textSecondary)
                    .frame(width: KelinSize.minimumTouchTarget, height: KelinSize.minimumTouchTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "返回"))

            Spacer(minLength: 0)

            Text(String(localized: "留言卡"))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
                .lineLimit(1)
                .onTapGesture(perform: dismissKeyboard)

            Spacer(minLength: 0)

            Button {
                Task { await viewModel.clearPreparedCard() }
            } label: {
                Text(String(localized: "清空"))
                    .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                    .frame(minWidth: KelinSize.minimumTouchTarget, minHeight: KelinSize.minimumTouchTarget)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "清空纸条"))
        }
        .padding(.horizontal, KelinSpacing.compact)
        .frame(height: KelinSize.minimumTouchTarget)
    }

    private var banner: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(KelinColor.accentWarm)
                .frame(width: 6, height: 6)
            Text(String(localized: "它出门时会把这张卡留下。"))
                .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(KelinColor.surfaceSecondary.opacity(0.5))
        .clipShape(Capsule())
        .frame(maxWidth: .infinity)
    }

    private var noteCard: some View {
        VStack(alignment: .leading, spacing: KelinSpacing.compact) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(KelinColor.accent)
                    Text(String(localized: "心绪纸条"))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                }
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(KelinColor.accentWarm)
                        .frame(width: 6, height: 6)
                    Text(String(localized: "待装入"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.accentWarm)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(KelinColor.accentSurface.opacity(0.7))
                .clipShape(Capsule())
            }

            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .topLeading) {
                    if viewModel.letterNote.isEmpty {
                        Text(String(localized: "写一句想让它带去的话"))
                            .kelinTypography(KelinTypography.body, color: KelinColor.textSecondary.opacity(0.5))
                            .padding(.top, 8)
                            .padding(.leading, 4)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $viewModel.letterNote)
                        .font(.system(size: 15))
                        .foregroundStyle(KelinColor.textPrimary)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 72)
                        .focused($focusedField, equals: .note)
                        .onChange(of: viewModel.letterNote) { _, newValue in
                            if newValue.count > noteLimit {
                                viewModel.letterNote = String(newValue.prefix(noteLimit))
                            }
                        }
                }

                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: "bookmark")
                            .font(.system(size: 12, weight: .medium))
                        Text(String(localized: "随身便签"))
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                    Spacer()
                    Text("\(viewModel.letterNote.count)/\(noteLimit)")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundStyle(KelinColor.textSecondary)
                }
            }
            .padding(12)
            .background(KelinColor.surfaceSecondary.opacity(0.4))
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
    }

    private var voiceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Button(action: toggleVoice) {
                    Image(systemName: voiceSymbol)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(KelinColor.accent)
                        .frame(width: 44, height: 44)
                        .background(KelinColor.accentSurface)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(voiceAccessibilityLabel)

                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "随行私语"))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                    HStack(spacing: 6) {
                        Circle()
                            .fill(KelinColor.accent)
                            .frame(width: 6, height: 6)
                        Text(clock(viewModel.letterVoiceDuration))
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundStyle(KelinColor.textSecondary)
                    }
                }

                waveform
                    .frame(maxWidth: .infinity)

                Button(action: rerecord) {
                    Text(viewModel.letterVoiceURL == nil ? String(localized: "录一段") : String(localized: "重录"))
                        .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                        .frame(minHeight: KelinSize.minimumTouchTarget)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 6) {
                Image(systemName: "info.circle")
                    .font(.system(size: 12, weight: .medium))
                Text(voiceMessage ?? String(localized: "超过 30 秒在松手时截停并提示已满"))
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(KelinColor.textSecondary.opacity(0.75))

            TextField(String(localized: "短标题，可空"), text: $viewModel.letterVoiceTitle)
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.textPrimary)
                .focused($focusedField, equals: .voiceTitle)
                .onChange(of: viewModel.letterVoiceTitle) { _, newValue in
                    if newValue.count > 12 {
                        viewModel.letterVoiceTitle = String(newValue.prefix(12))
                    }
                }
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
    }

    private var waveform: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(Array(waveHeights.enumerated()), id: \.offset) { _, height in
                Capsule()
                    .fill(KelinColor.accent.opacity(viewModel.letterVoiceURL == nil && !isRecording ? 0.35 : 0.85))
                    .frame(width: 2.5, height: height)
            }
        }
        .frame(height: 36)
        .accessibilityHidden(true)
    }

    private var photoCard: some View {
        HStack(spacing: 12) {
            photoThumbnail
            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "窗边剪影"))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
                if let data = viewModel.letterPhotoData {
                    Text("\(String(localized: "剪影.jpg")) · \(byteLabel(data.count))")
                        .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Circle()
                            .fill(KelinColor.accentCold)
                            .frame(width: 4, height: 4)
                        Text(String(localized: "已附着在卡背"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(KelinColor.accentCold)
                    }
                } else {
                    Text(String(localized: "还没有剪影"))
                        .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            TextField(String(localized: "信物名，可空"), text: $viewModel.letterImageTitle)
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.textPrimary)
                .focused($focusedField, equals: .imageTitle)
                .onChange(of: viewModel.letterImageTitle) { _, newValue in
                    if newValue.count > 12 {
                        viewModel.letterImageTitle = String(newValue.prefix(12))
                    }
                }
            TextField(String(localized: "一句说明，可空"), text: $viewModel.letterImageCaption)
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.textSecondary)
                .focused($focusedField, equals: .imageCaption)
                .onChange(of: viewModel.letterImageCaption) { _, newValue in
                    if newValue.count > 40 {
                        viewModel.letterImageCaption = String(newValue.prefix(40))
                    }
                }

            if viewModel.letterPhotoData == nil {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Text(String(localized: "添加"))
                        .font(.system(size: 13))
                        .foregroundStyle(KelinColor.textSecondary)
                        .frame(minHeight: KelinSize.minimumTouchTarget)
                }
            } else {
                HStack(spacing: 0) {
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Text(String(localized: "更换"))
                            .font(.system(size: 13))
                            .foregroundStyle(KelinColor.textSecondary)
                            .frame(minHeight: KelinSize.minimumTouchTarget)
                    }
                    Rectangle()
                        .fill(KelinColor.surfaceSecondary)
                        .frame(width: 1, height: 12)
                    Button(action: removePhoto) {
                        Text(String(localized: "去掉"))
                            .kelinTypography(KelinTypography.secondary, color: KelinColor.danger.opacity(0.85))
                            .frame(minHeight: KelinSize.minimumTouchTarget)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
    }

    private var photoThumbnail: some View {
        ZStack(alignment: .bottomTrailing) {
            Group {
                if let data = viewModel.letterPhotoData, let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    LinearGradient(
                        colors: [
                            Color(hex: 0x2A3350),
                            KelinColor.accent.opacity(0.45),
                            KelinColor.accentWarm.opacity(0.35),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
            }
            .frame(width: 64, height: 64)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            Image(systemName: "photo")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(KelinColor.textPrimary.opacity(0.9))
                .padding(4)
        }
        .accessibilityHidden(true)
    }

    private var ruleCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "location.circle")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(KelinColor.accent)
                .frame(width: 32, height: 32)
                .background(KelinColor.accentSurface)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "它会根据心情与天气自主探访。这张卡片将悄悄封在它的口袋里，在敲开好友门扉时递交。"))
                    .font(.system(size: 14))
                    .foregroundStyle(KelinColor.textPrimary.opacity(0.9))
                    .fixedSize(horizontal: false, vertical: true)
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "lock")
                        .font(.system(size: 12, weight: .medium))
                        .padding(.top, 2)
                    Text(String(localized: "准备页不做好友选择。去谁家仍由出门规则决定。"))
                        .font(.system(size: 12))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(KelinColor.textSecondary)
            }
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfaceSecondary.opacity(0.4))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var submitBlock: some View {
        VStack(spacing: 10) {
            Button(action: packCard) {
                HStack(spacing: 8) {
                    Image(systemName: packPhase.symbol)
                        .font(.system(size: 16, weight: .semibold))
                    Text(packPhase.title)
                        .font(.system(size: 15, weight: .semibold))
                }
                .foregroundStyle(KelinColor.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: KelinSize.primaryButtonHeight)
                .background(packPhase == .packed ? KelinColor.success : KelinColor.accent)
                .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
                .shadow(color: KelinColor.accent.opacity(packPhase == .ready ? 0.28 : 0), radius: 16, y: 8)
            }
            .buttonStyle(.plain)
            .disabled(packPhase != .ready || !viewModel.letterCanSubmit)

            Text(String(localized: "不准备的话，它会留下默认的一句。"))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                .multilineTextAlignment(.center)
        }
        .padding(.top, KelinSpacing.compact)
    }

    private var pageBackground: some View {
        KelinColor.backgroundBase
            .ignoresSafeArea()
            .overlay {
                RadialGradient(
                    colors: [KelinColor.backgroundCenter, KelinColor.backgroundEdge],
                    center: UnitPoint(x: 0.5, y: 0.4),
                    startRadius: 0,
                    endRadius: 520
                )
                .ignoresSafeArea()
            }
    }

    private var voiceSymbol: String {
        if isRecording {
            return "stop.fill"
        }
        if isPlaying {
            return "pause.fill"
        }
        if viewModel.letterVoiceURL == nil {
            return "mic.fill"
        }
        return "play.fill"
    }

    private var voiceAccessibilityLabel: String {
        if isRecording {
            return String(localized: "停止录音")
        }
        if isPlaying {
            return String(localized: "暂停私语")
        }
        if viewModel.letterVoiceURL == nil {
            return String(localized: "开始录音")
        }
        return String(localized: "播放私语录音")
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
        if viewModel.letterVoiceURL == nil {
            beginRecording()
        } else {
            beginPlayback()
        }
    }

    private func rerecord() {
        stopAudio()
        viewModel.removeLetterVoice()
        voiceMessage = nil
        waveHeights = Self.restingWave
        if viewModel.letterVoiceURL == nil {
            beginRecording()
        }
    }

    private func beginRecording() {
        let session = AVAudioSession.sharedInstance()
        session.requestRecordPermission { granted in
            Task { @MainActor in
                guard granted else {
                    voiceMessage = String(localized: "需要麦克风才能留下私语")
                    return
                }
                startRecorder()
            }
        }
    }

    private func startRecorder() {
        stopAudio()
        viewModel.removeLetterVoice()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("kelin-letter-voice.m4a")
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
            viewModel.letterVoiceCapped = false
            watchRecording()
        } catch {
            voiceMessage = String(localized: "这次没有录上")
        }
    }

    private func watchRecording() {
        recordingWatch?.cancel()
        recordingWatch = Task { @MainActor in
            while !Task.isCancelled, let recorder, recorder.isRecording {
                viewModel.letterVoiceDuration = recorder.currentTime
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
        let duration = recorder?.currentTime ?? viewModel.letterVoiceDuration
        let url = recorder?.url
        recorder?.stop()
        recorder = nil
        isRecording = false
        waveHeights = Self.restingWave
        guard let url, duration > 0.3 else {
            viewModel.removeLetterVoice()
            voiceMessage = String(localized: "再留久一点")
            return
        }
        viewModel.letterVoiceURL = url
        viewModel.letterVoiceDuration = min(duration, 30)
        viewModel.letterVoiceCapped = capped
        if capped {
            voiceMessage = String(localized: "已满 30 秒，松手时已截停")
        }
    }

    private func beginPlayback() {
        guard let url = viewModel.letterVoiceURL else { return }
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
            voiceMessage = String(localized: "这段私语打不开")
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
        waveHeights = waveHeights.map { _ in CGFloat(Int.random(in: 8...28)) }
    }

    private func removePhoto() {
        photoItem = nil
        viewModel.removeLetterPhoto()
    }

    private func dismissKeyboard() {
        focusedField = nil
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }

    private func packCard() {
        guard packPhase == .ready, viewModel.letterCanSubmit else { return }
        stopAudio()
        packPhase = .packing
        let voiceData = viewModel.letterVoiceURL.flatMap { try? Data(contentsOf: $0) }
        let imageJPEG = viewModel.letterPhotoData.flatMap(Self.jpegData)
        packWatch = Task { @MainActor in
            let saved = await viewModel.savePreparedCard(voiceData: voiceData, imageJPEG: imageJPEG)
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
        let kilobytes = max(Double(count) / 1024, 1)
        return String(format: "%.0fKB", kilobytes)
    }

    private static let restingWave: [CGFloat] = [8, 14, 20, 28, 16, 24, 12, 22, 26, 18, 8]
}

private enum LetterCardField: Hashable {
    case note
    case voiceTitle
    case imageTitle
    case imageCaption
}

private enum LetterPackPhase: Equatable {
    case ready
    case packing
    case packed

    var title: String {
        switch self {
        case .ready:
            String(localized: "给它带上")
        case .packing:
            String(localized: "封入随身口袋中...")
        case .packed:
            String(localized: "已装好，静候它出发")
        }
    }

    var symbol: String {
        switch self {
        case .ready:
            "envelope.fill"
        case .packing:
            "arrow.triangle.2.circlepath"
        case .packed:
            "checkmark.circle.fill"
        }
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
