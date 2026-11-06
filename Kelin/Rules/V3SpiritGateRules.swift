import Foundation

enum V3GatedListState: Equatable, Sendable {
    case spiritRequired
    case empty
    case content
    case failed(AppError)
}

enum V3SpiritGateRules {
    static func hasSpirit(snapshot: BootstrapSnapshot?) -> Bool {
        snapshot?.spirit != nil
    }

    /// 传艺 / 问艺写操作与列表拉取前调用；无精灵时不发 V3 请求。
    static func requireSpirit(snapshot: BootstrapSnapshot?) throws -> Spirit {
        guard let spirit = snapshot?.spirit else {
            throw AppError.notFound
        }
        return spirit
    }

    /// 区分「无精灵」与「有精灵但列表为空」；无精灵时即使未请求也不展示 sample 成功态。
    static func listLoadState(
        hasSpirit: Bool,
        itemCount: Int?,
        fetchError: AppError?
    ) -> V3GatedListState {
        guard hasSpirit else {
            return .spiritRequired
        }
        if let fetchError {
            return .failed(fetchError)
        }
        guard let itemCount else {
            return .content
        }
        if itemCount == 0 {
            return .empty
        }
        return .content
    }
}
