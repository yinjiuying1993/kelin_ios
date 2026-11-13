import Foundation
import UIKit

@MainActor
@Observable
final class OwnSpiritViewModel {
    private(set) var originalName: String
    private(set) var stageTitle: String
    private(set) var companionDayText: String
    private(set) var inviteCode: String

    private(set) var nickname = ""
    private(set) var avatarJPEG: Data?
    private(set) var remoteAvatar: UIImage?
    private(set) var helpText = ""
    private(set) var skills: [AskSpiritPublicSkill] = []
    private(set) var skillCountText = OwnSpiritRules.skillCountText(count: 0)
    private(set) var isLoadingPublic = false
    private(set) var publicFailed = false
    private(set) var isSaving = false
    private(set) var statusMessage: String?
    private(set) var statusIsSuccess = false

    private let remote: (any OwnSpiritRemoteService)?
    private var isOffline: Bool
    private var savedNickname = ""
    private var avatarIsDefault = true
    private var pendingRestore = false
    private var savedAvatarURL: String?

    init(
        spirit: Spirit,
        remote: (any OwnSpiritRemoteService)? = nil,
        isOffline: Bool
    ) {
        originalName = spirit.name
        stageTitle = OwnSpiritRules.stageTitle(spirit.stage)
        companionDayText = OwnSpiritRules.companionDayText(createdAt: spirit.createdAt)
        inviteCode = spirit.inviteCode
        self.remote = remote
        self.isOffline = isOffline
    }

    var showsRestoreDefault: Bool {
        if pendingRestore { return false }
        return avatarJPEG != nil || !avatarIsDefault
    }

    var displayedAvatar: UIImage? {
        if pendingRestore { return nil }
        if let avatarJPEG, let image = UIImage(data: avatarJPEG) {
            return image
        }
        return remoteAvatar
    }

    var shownName: String {
        OwnSpiritRules.displayName(original: originalName, nickname: nickname)
    }

    var canSave: Bool {
        !isSaving && OwnSpiritRules.canSave(
            nickname: nickname,
            savedNickname: savedNickname,
            avatarJPEG: avatarJPEG ?? (pendingRestore ? Data() : nil),
            savedAvatarJPEG: nil
        )
    }

    func applyEnvironment(isOffline: Bool) {
        self.isOffline = isOffline
    }

    func load() async {
        guard let remote else { return }
        if isOffline {
            publicFailed = true
            return
        }
        isLoadingPublic = true
        publicFailed = false
        defer { isLoadingPublic = false }
        do {
            await apply(try await remote.fetchMine())
        } catch {
            publicFailed = true
        }
    }

    func setNickname(_ value: String) {
        nickname = value
        clearStatus()
    }

    func commitDisplayedNickname(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed == originalName {
            setNickname("")
        } else {
            setNickname(trimmed)
        }
    }

    func applyImageData(_ data: Data) {
        guard let jpeg = OwnSpiritImagePrep.jpeg(from: data) else {
            statusMessage = String(localized: "这张图片不能用")
            statusIsSuccess = false
            return
        }
        avatarJPEG = jpeg
        pendingRestore = false
        clearStatus()
    }

    func restoreDefaultAvatar() {
        avatarJPEG = nil
        pendingRestore = !avatarIsDefault
        clearStatus()
    }

    func save() {
        let trimmed = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count <= OwnSpiritRules.nicknameLimit else { return }
        guard canSave else { return }
        guard let remote else {
            nickname = savedNickname
            avatarJPEG = nil
            pendingRestore = false
            statusMessage = String(localized: "这次没有保存")
            statusIsSuccess = false
            return
        }
        let nicknameChanged = trimmed != savedNickname
        let jpeg = avatarJPEG
        let shouldRestore = pendingRestore
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                if nicknameChanged {
                    let profile = try await remote.updateNickname(trimmed)
                    await apply(profile)
                }
                if let jpeg {
                    let profile = try await remote.uploadAvatar(jpeg)
                    await apply(profile)
                } else if shouldRestore {
                    let profile = try await remote.restoreDefaultAvatar()
                    await apply(profile)
                }
                statusMessage = String(localized: "已保存")
                statusIsSuccess = true
            } catch {
                nickname = savedNickname
                avatarJPEG = nil
                pendingRestore = false
                statusMessage = String(localized: "这次没有保存")
                statusIsSuccess = false
                if let savedAvatarURL {
                    await loadAvatar(from: savedAvatarURL)
                }
            }
        }
    }

    private func apply(_ profile: OwnSpiritProfile) async {
        originalName = profile.name
        nickname = profile.nickname?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        savedNickname = nickname
        avatarIsDefault = profile.avatarIsDefault
        savedAvatarURL = profile.avatarURL
        avatarJPEG = nil
        pendingRestore = false
        if let stage = SpiritStage(rawValue: profile.stage) {
            stageTitle = OwnSpiritRules.stageTitle(stage)
        }
        companionDayText = String(localized: "相伴第 \(profile.companionDays) 天")
        inviteCode = profile.inviteCode
        helpText = OwnSpiritRules.helpText(count: profile.helpCount)
        skills = profile.skills.enumerated().map { index, skill in
            let cold = index.isMultiple(of: 2)
            return AskSpiritPublicSkill(
                id: skill.title,
                title: skill.title,
                rankTitle: skill.rankName ?? "",
                summary: "",
                symbol: cold ? "aqi.medium" : "square.and.pencil",
                rankTint: cold ? .cold : .warm
            )
        }
        skillCountText = OwnSpiritRules.skillCountText(count: skills.count)
        publicFailed = false
        await loadAvatar(from: profile.avatarURL)
    }

    private func loadAvatar(from urlString: String?) async {
        remoteAvatar = nil
        guard let urlString, let url = URL(string: urlString) else { return }
        guard let (data, response) = try? await URLSession.shared.data(from: url),
              let http = response as? HTTPURLResponse,
              http.statusCode == 200,
              let image = UIImage(data: data)
        else {
            return
        }
        remoteAvatar = image
    }

    private func clearStatus() {
        statusMessage = nil
        statusIsSuccess = false
    }
}

enum OwnSpiritImagePrep {
    static let maxUploadBytes = 5_000_000

    static func jpeg(from data: Data) -> Data? {
        guard !data.isEmpty, let image = UIImage(data: data) else {
            return nil
        }
        let maxSide: CGFloat = 512
        let longest = max(image.size.width, image.size.height)
        let scale = longest > 0 ? min(1, maxSide / longest) : 1
        let target = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let rendered = UIGraphicsImageRenderer(size: target).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        guard let jpeg = rendered.jpegData(compressionQuality: 0.82),
              jpeg.count <= maxUploadBytes
        else {
            return nil
        }
        return jpeg
    }
}
