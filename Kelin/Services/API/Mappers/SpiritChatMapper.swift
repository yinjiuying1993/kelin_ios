import Foundation

struct OwnSpiritSkill: Equatable, Sendable {
    let title: String
    let rankName: String?
}

struct OwnSpiritProfile: Equatable, Sendable {
    let id: UUID
    let name: String
    let nickname: String?
    let avatarURL: String?
    let avatarIsDefault: Bool
    let stage: String
    let companionDays: Int
    let inviteCode: String
    let helpCount: Int
    let skills: [OwnSpiritSkill]

    var displayName: String {
        let trimmed = nickname?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? name : trimmed
    }
}

struct SpiritChatListItem: Equatable, Sendable, Identifiable {
    var id: UUID { threadID }
    let threadID: UUID
    let spiritID: UUID
    let displayName: String
    let avatarURL: String?
    let peerAvailable: Bool
    let text: String
    let createdAt: Date
    let unread: Int
}

struct SpiritChatListPage: Equatable, Sendable {
    let items: [SpiritChatListItem]
    let unreadTotal: Int
    let hasMore: Bool
    let nextCursor: String?
}

struct SpiritChatMessage: Equatable, Sendable, Identifiable {
    let id: UUID
    let seq: Int
    let mine: Bool
    let text: String
    let createdAt: Date
    var pendingClientID: UUID? = nil
    var hasServerTime: Bool = true
}

struct SpiritChatOpen: Equatable, Sendable {
    let threadID: UUID?
    let peerAvailable: Bool
    let displayName: String
    let avatarURL: String?
    let ownDisplayName: String
    let ownAvatarURL: String?
    let messages: [SpiritChatMessage]
    let hasMore: Bool
    let nextCursor: String?
}

struct SpiritChatMessagePage: Equatable, Sendable {
    let items: [SpiritChatMessage]
    let hasMore: Bool
    let nextCursor: String?
}

enum SpiritChatMapper {
    static func mapOwn(_ dto: OwnSpiritProfileDTO) -> OwnSpiritProfile {
        OwnSpiritProfile(
            id: dto.id,
            name: dto.name,
            nickname: dto.nickname,
            avatarURL: dto.avatarURL,
            avatarIsDefault: dto.avatarIsDefault,
            stage: dto.stage,
            companionDays: dto.companionDays,
            inviteCode: dto.inviteCode,
            helpCount: dto.helpCount,
            skills: dto.skills.map { OwnSpiritSkill(title: $0.title, rankName: $0.rankName) }
        )
    }

    static func mapList(_ dto: SpiritChatListPageDTO) -> SpiritChatListPage {
        SpiritChatListPage(
            items: dto.items.map {
                SpiritChatListItem(
                    threadID: $0.threadID,
                    spiritID: $0.spiritID,
                    displayName: $0.displayName,
                    avatarURL: $0.avatarURL,
                    peerAvailable: $0.peerAvailable,
                    text: $0.text,
                    createdAt: $0.createdAt,
                    unread: $0.unread
                )
            },
            unreadTotal: dto.unreadTotal,
            hasMore: dto.hasMore,
            nextCursor: dto.nextCursor
        )
    }

    static func mapOpen(_ dto: SpiritChatOpenDTO) -> SpiritChatOpen {
        SpiritChatOpen(
            threadID: dto.threadID,
            peerAvailable: dto.peerAvailable,
            displayName: dto.displayName,
            avatarURL: dto.avatarURL,
            ownDisplayName: dto.ownDisplayName,
            ownAvatarURL: dto.ownAvatarURL,
            messages: dto.messages.sorted { $0.seq < $1.seq }.map(mapMessage),
            hasMore: dto.hasMore,
            nextCursor: dto.nextCursor
        )
    }

    static func mapMessages(_ dto: SpiritChatMessagePageDTO) -> SpiritChatMessagePage {
        SpiritChatMessagePage(
            items: dto.items.sorted { $0.seq < $1.seq }.map(mapMessage),
            hasMore: dto.hasMore,
            nextCursor: dto.nextCursor
        )
    }

    private static func mapMessage(_ dto: SpiritChatMessageDTO) -> SpiritChatMessage {
        SpiritChatMessage(
            id: dto.id,
            seq: dto.seq,
            mine: dto.mine,
            text: dto.text,
            createdAt: dto.createdAt
        )
    }
}
