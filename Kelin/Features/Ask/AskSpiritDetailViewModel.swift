import Foundation

@MainActor
@Observable
final class AskSpiritDetailViewModel {
    private(set) var profile: AskSpiritProfile?
    private(set) var isLoading = false
    private(set) var loadError: AppError?

    private let spiritID: String
    private let askService: any AskServiceProtocol
    private let usesRemoteAPI: Bool
    private var isOffline: Bool

    init(
        spiritID: String,
        askService: any AskServiceProtocol,
        usesRemoteAPI: Bool,
        isOffline: Bool
    ) {
        self.spiritID = spiritID
        self.askService = askService
        self.usesRemoteAPI = usesRemoteAPI
        self.isOffline = isOffline
    }

    var loadErrorMessage: String? {
        loadError.map { ErrorCopy.app($0).message }
    }

    func applyEnvironment(isOffline: Bool) {
        self.isOffline = isOffline
    }

    func load() async {
        if isOffline {
            loadError = .networkUnavailable
            profile = nil
            return
        }

        guard let uuid = UUID(uuidString: spiritID) else {
            loadError = .notFound
            profile = nil
            return
        }

        isLoading = true
        loadError = nil
        defer { isLoading = false }

        do {
            let remote = try await askService.fetchSpiritPublicProfile(spiritID: uuid)
            profile = AskMapper.presentationProfile(remote)
        } catch let error as AppError {
            loadError = error
            profile = nil
        } catch {
            loadError = .unknown(requestID: "")
            profile = nil
        }
    }
}
