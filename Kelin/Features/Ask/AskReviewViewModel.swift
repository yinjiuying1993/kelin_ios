import Foundation

@MainActor
@Observable
final class AskReviewViewModel {
    private(set) var snapshot: AskReviewSnapshot?
    private(set) var isLoading = false
    private(set) var isSubmitting = false
    private(set) var loadError: AppError?
    private(set) var submitError: AppError?
    private(set) var lockedRating: String?

    var selection: AskRatingChoice = .satisfied

    private let questionID: String
    private let askService: any AskServiceProtocol
    private let clientIDs: V3ClientIDStore
    private let accountUserID: () -> UUID?
    private let usesRemoteAPI: Bool
    private var isOffline: Bool

    init(
        questionID: String,
        askService: any AskServiceProtocol,
        clientIDs: V3ClientIDStore,
        accountUserID: @escaping () -> UUID?,
        usesRemoteAPI: Bool,
        isOffline: Bool
    ) {
        self.questionID = questionID
        self.askService = askService
        self.clientIDs = clientIDs
        self.accountUserID = accountUserID
        self.usesRemoteAPI = usesRemoteAPI
        self.isOffline = isOffline
    }

    var isRatingLocked: Bool { lockedRating != nil }

    var canSubmit: Bool {
        snapshot != nil && !isRatingLocked && !isSubmitting && !isOffline && !isLoading
    }

    var loadErrorMessage: String? {
        loadError.map { ErrorCopy.app($0).message }
    }

    var submitErrorMessage: String? {
        submitError.map { ErrorCopy.app($0).message }
    }

    func applyEnvironment(isOffline: Bool) {
        self.isOffline = isOffline
    }

    func load() async {
        if isOffline {
            loadError = .networkUnavailable
            snapshot = nil
            return
        }

        isLoading = true
        loadError = nil
        defer { isLoading = false }

        if usesRemoteAPI {
            await loadRemote()
        } else {
            loadMock()
        }
    }

    @discardableResult
    func submit() async -> Bool {
        guard canSubmit, let snapshot else { return false }
        submitError = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            guard let accountUserID = accountUserID() else {
                throw AppError.unauthenticated
            }

            let clientID = try await clientIDs.clientID(
                for: V3ClientIDStore.askRatingKey(snapshot.questionID),
                accountUserID: accountUserID
            )
            let returned = try await askService.submitRating(
                questionID: snapshot.questionID,
                clientID: clientID,
                rating: selection.apiRating
            )
            applyLockedRating(returned)
            try? await clientIDs.forget(
                key: V3ClientIDStore.askRatingKey(snapshot.questionID),
                accountUserID: accountUserID
            )
            return true
        } catch let error as AppError {
            submitError = error
            return false
        } catch {
            submitError = .unknown(requestID: "")
            return false
        }
    }

    private func loadRemote() async {
        guard let uuid = UUID(uuidString: questionID) else {
            loadError = .notFound
            snapshot = nil
            return
        }

        do {
            let record = try await askService.fetchQuestion(questionID: uuid)
            snapshot = AskMapper.mapReviewSnapshot(record)
            if record.rated, let rating = record.rating {
                applyLockedRating(rating)
            }
        } catch let error as AppError {
            loadError = error
            snapshot = nil
        } catch {
            loadError = .unknown(requestID: "")
            snapshot = nil
        }
    }

    private func loadMock() {
        guard let snapshot = AskBoard.sample.reviewSnapshot(questionID: questionID) else {
            loadError = .notFound
            self.snapshot = nil
            return
        }
        self.snapshot = snapshot
        if let record = AskBoard.sample.record(id: questionID),
           case let .pleased(label) = record.review
        {
            applyLockedRating(normalizedLocalRating(label))
        }
    }

    private func applyLockedRating(_ rating: String) {
        lockedRating = rating
        if let choice = AskRatingChoice(apiRating: rating) {
            selection = choice
        }
    }

    private func normalizedLocalRating(_ label: String) -> String {
        if label == String(localized: "略有欠缺") {
            return AskRatingChoice.unsatisfied.apiRating
        }
        if let choice = AskRatingChoice(apiRating: label) {
            return choice.apiRating
        }
        return label
    }
}
