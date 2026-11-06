import Foundation

@MainActor
@Observable
final class CraftRedeemViewModel {
    private(set) var status: CraftRedeemStatus?
    private(set) var isLoading = false
    private(set) var loadError: AppError?

    private let craftService: any CraftServiceProtocol
    private let usesRemoteAPI: Bool
    private var isOffline: Bool
    private let fallbackTreasury: CraftTreasury

    init(
        craftService: any CraftServiceProtocol,
        usesRemoteAPI: Bool,
        isOffline: Bool,
        fallbackTreasury: CraftTreasury
    ) {
        self.craftService = craftService
        self.usesRemoteAPI = usesRemoteAPI
        self.isOffline = isOffline
        self.fallbackTreasury = fallbackTreasury
    }

    var treasury: CraftTreasury {
        status?.treasury ?? fallbackTreasury
    }

    var isEligibleForContact: Bool {
        status?.eligible == true
    }

    var hasCompletedRedeem: Bool {
        status?.redeemed == true
    }

    var loadErrorMessage: String? {
        loadError.map { ErrorCopy.app($0).message }
    }

    func applyEnvironment(isOffline: Bool) {
        self.isOffline = isOffline
    }

    func load() async {
        loadError = nil

        if isOffline {
            loadError = .networkUnavailable
            return
        }

        if !usesRemoteAPI {
            status = CraftRedeemStatus(
                eligible: fallbackTreasury.points >= CraftPresentationRules.redeemThresholdPoints,
                totalPoints: fallbackTreasury.points,
                redeemed: false
            )
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            status = try await craftService.fetchRedeemStatus()
        } catch let error as AppError {
            loadError = error
        } catch {
            loadError = .unknown(requestID: "")
        }
    }
}
