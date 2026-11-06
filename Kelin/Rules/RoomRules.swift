import Foundation

enum RoomRules {
    static func makeScene(from input: RoomRulesInput) -> RoomSceneModel {
        let primaryState = displayedStatus(room: input.room?.status, spirit: input.spirit.status)

        return RoomSceneModel(
            primaryState: primaryState,
            isOffline: input.isOffline,
            title: title(for: primaryState, spiritName: input.spirit.name),
            statusText: input.room?.textStatus ?? fallbackStatusText(for: primaryState),
            offlineBannerText: input.isOffline ? offlineBannerText : nil,
            letter: primaryLetters(letterKey: input.room?.letterKey).first,
            spiritVisible: spiritVisible(for: primaryState),
            primaryDockAction: primaryDockAction(for: primaryState, isOffline: input.isOffline),
            stageImageName: stageImageName(roomKey: input.room?.stageImageKey)
        )
    }

    static func stageImageName(roomKey: String?) -> String {
        switch roomKey {
        case "whelp_image", "formed_image", "awake_image":
            return roomKey ?? "whelp_image"
        default:
            return "whelp_image"
        }
    }

    static func displayedStatus(room: SpiritStatus?, spirit: SpiritStatus) -> SpiritStatus {
        guard let room else {
            return spirit
        }
        return resolvePrimaryState(from: [room, spirit])
    }

    static func resolvePrimaryState(_ status: SpiritStatus) -> SpiritStatus {
        status
    }

    static func resolvePrimaryState(from candidates: [SpiritStatus]) -> SpiritStatus {
        let priority: [SpiritStatus] = [.lost, .study, .away, .home]
        for state in priority where candidates.contains(state) {
            return state
        }
        return candidates.first ?? .home
    }

    static func primaryLetters(letterKey: String?) -> [RoomLetter] {
        guard let letter = mapLetter(letterKey) else {
            return []
        }
        return [letter]
    }

    static func mapLetter(_ titleKey: String?) -> RoomLetter? {
        guard let titleKey, !titleKey.isEmpty else {
            return nil
        }
        if titleKey == "promise_due" || titleKey == "room.letter.promise" {
            return nil
        }

        return RoomLetter(
            titleKey: titleKey,
            displayTitle: localizedLetterTitle(for: titleKey)
        )
    }

    private static func title(for state: SpiritStatus, spiritName: String) -> String {
        switch state {
        case .home:
            spiritName
        case .study:
            String(localized: "它出去学了")
        case .away:
            String(localized: "它去了朋友家")
        case .lost:
            String(localized: "它不在")
        }
    }

    private static func fallbackStatusText(for state: SpiritStatus) -> String {
        switch state {
        case .home:
            return String(localized: "在家")
        case .study:
            return String(localized: "它出去学了")
        case .away:
            return String(localized: "它去了朋友家")
        case .lost:
            return String(localized: "房间里还留着一点温度")
        }
    }

    private static var offlineBannerText: String {
        String(localized: "连不上，房间还在")
    }

    private static func spiritVisible(for state: SpiritStatus) -> Bool {
        state == .home
    }

    private static func primaryDockAction(
        for state: SpiritStatus,
        isOffline: Bool
    ) -> RoomDockAction {
        if isOffline {
            return .history
        }

        switch state {
        case .home:
            return .chat
        case .study:
            return .chat
        case .away:
            return .social
        case .lost:
            return .recall
        }
    }

    private static func localizedLetterTitle(for titleKey: String) -> String {
        switch titleKey {
        case "lost_recall", "room.letter.lost":
            String(localized: "我想起那盏坏掉的灯。")
        case "study_pact":
            String(localized: "共学回讲")
        case "away_visit", "room.letter.visit":
            String(localized: "有客来过")
        case "care_in_app", "room.letter.care":
            String(localized: "它想你了")
        case "pact_ready", "room.letter.pact":
            String(localized: "今天的约定")
        default:
            titleKey
        }
    }
}

enum RoomStatusCopy {
    /// 服务端 `text_status` 有时是状态键本身，不能当成首页文案。
    static func userFacing(_ text: String) -> String {
        switch text.lowercased() {
        case "home", "away", "study", "lost":
            ""
        default:
            text
        }
    }
}

enum PresenceShortCopy {
    static func line(for status: SpiritStatus) -> String? {
        switch status {
        case .study:
            String(localized: "它在学。")
        case .away:
            String(localized: "它去了朋友家，去看行程。")
        case .home, .lost:
            nil
        }
    }

    static func route(for status: SpiritStatus) -> Route? {
        switch status {
        case .away:
            .social
        case .home, .study, .lost:
            nil
        }
    }

    static func actionTitle(for status: SpiritStatus) -> String? {
        switch status {
        case .away:
            String(localized: "看行程")
        case .home, .study, .lost:
            nil
        }
    }
}
