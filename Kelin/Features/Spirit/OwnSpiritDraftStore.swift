import Foundation

struct OwnSpiritDraft: Equatable, Sendable {
    var nickname: String
    var avatarJPEG: Data?

    static let empty = OwnSpiritDraft(nickname: "", avatarJPEG: nil)
}

struct OwnSpiritDraftStore: Sendable {
    let root: URL

    static let live: OwnSpiritDraftStore = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return OwnSpiritDraftStore(root: base.appendingPathComponent("OwnSpirit", isDirectory: true))
    }()

    func load(spiritID: UUID) -> OwnSpiritDraft {
        let directory = directory(for: spiritID)
        let nickname = (try? String(
            contentsOf: directory.appendingPathComponent("nickname.txt"),
            encoding: .utf8
        )) ?? ""
        let avatarJPEG = try? Data(contentsOf: directory.appendingPathComponent("avatar.jpg"))
        return OwnSpiritDraft(nickname: nickname, avatarJPEG: avatarJPEG)
    }

    func save(spiritID: UUID, nickname: String, avatarJPEG: Data?) throws {
        let directory = directory(for: spiritID)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let nicknameURL = directory.appendingPathComponent("nickname.txt")
        if nickname.isEmpty {
            if FileManager.default.fileExists(atPath: nicknameURL.path) {
                try FileManager.default.removeItem(at: nicknameURL)
            }
        } else {
            try nickname.write(to: nicknameURL, atomically: true, encoding: .utf8)
        }

        let avatarURL = directory.appendingPathComponent("avatar.jpg")
        if let avatarJPEG {
            try avatarJPEG.write(to: avatarURL, options: .atomic)
        } else if FileManager.default.fileExists(atPath: avatarURL.path) {
            try FileManager.default.removeItem(at: avatarURL)
        }
    }

    private func directory(for spiritID: UUID) -> URL {
        root.appendingPathComponent(spiritID.uuidString, isDirectory: true)
    }
}
