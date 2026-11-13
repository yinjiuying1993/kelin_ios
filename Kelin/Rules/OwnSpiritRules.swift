import Foundation

enum OwnSpiritRules {
    static let nicknameLimit = 12

    static func displayName(original: String, nickname: String) -> String {
        let trimmed = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? original : trimmed
    }

    static func limitedNickname(_ raw: String) -> String {
        if raw.count <= nicknameLimit {
            return raw
        }
        return String(raw.prefix(nicknameLimit))
    }

    static func canSave(
        nickname: String,
        savedNickname: String,
        avatarJPEG: Data?,
        savedAvatarJPEG: Data?
    ) -> Bool {
        let trimmed = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count <= nicknameLimit else {
            return false
        }
        return trimmed != savedNickname || avatarJPEG != savedAvatarJPEG
    }

    static func stageTitle(_ stage: SpiritStage) -> String {
        switch stage {
        case .whelp:
            String(localized: "幼灵")
        case .formed:
            String(localized: "成形期")
        case .awake:
            String(localized: "觉醒")
        }
    }

    static func companionDayText(
        createdAt: Date,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> String {
        let start = calendar.startOfDay(for: createdAt)
        let end = calendar.startOfDay(for: now)
        let days = max(calendar.dateComponents([.day], from: start, to: end).day ?? 0, 0) + 1
        return String(localized: "相伴第 \(days) 天")
    }

    static func helpText(count: Int) -> String {
        if count == 0 {
            return String(localized: "还没帮过")
        }
        return String(localized: "帮过 \(count) 次")
    }

    static func skillCountText(count: Int) -> String {
        String(localized: "共 \(count) 项")
    }
}
