import Foundation

@MainActor
@Observable
final class WizardTarotViewModel {
    var questionText = ""

    private(set) var items: [WizardReadingListItem] = []
    private(set) var hasMore = false
    private(set) var isLoadingList = false
    private(set) var isLoadingMore = false
    private(set) var listError: AppError?
    private(set) var isInFlight = false

    private let service: any WizardRemoteService
    private var nextCursor: String?
    private var activeRequest: WizardTarotRequest?
    private var reusableRejection: WizardTarotRequest?
    private var abandonedClientIDs: Set<UUID> = []
    private var cachedReadings: [UUID: WizardTarotReading] = [:]

    init(service: any WizardRemoteService) {
        self.service = service
    }

    var questionCount: Int {
        WizardDivinationRules.codePointCount(questionText)
    }

    var questionOverLimit: Bool {
        questionCount > WizardDivinationRules.questionLimit
    }

    var canStart: Bool {
        !isInFlight && buildRequest(clientID: UUID()) != nil
    }

    func prepareSubmission() -> WizardTarotRequest? {
        guard !isInFlight else {
            return nil
        }
        let clientID = clientIDForCurrentQuestion()
        guard let request = buildRequest(clientID: clientID) else {
            return nil
        }
        activeRequest = request
        isInFlight = true
        return request
    }

    func markAbandoned() {
        if let activeRequest {
            abandonedClientIDs.insert(activeRequest.clientID)
        }
        isInFlight = false
        activeRequest = nil
    }

    func clearActiveAfterConflict() {
        activeRequest = nil
        isInFlight = false
        reusableRejection = nil
    }

    func clearActiveAfterNotFound() {
        activeRequest = nil
        isInFlight = false
    }

    func cachedReading(id: UUID) -> WizardTarotReading? {
        cachedReadings[id]
    }

    func loadInitial() async {
        isLoadingList = true
        listError = nil
        defer { isLoadingList = false }
        do {
            let page = try await service.listReadings(
                kind: .tarot,
                cursor: nil,
                limit: 30
            )
            items = page.items
            nextCursor = page.nextCursor
            hasMore = page.hasMore
        } catch let error as AppError where error == .invalidCursor {
            await reloadFromFirstPage()
        } catch let error as AppError {
            listError = error
            items = []
            nextCursor = nil
            hasMore = false
        } catch {
            listError = .unknown(requestID: "")
            items = []
            nextCursor = nil
            hasMore = false
        }
    }

    func refreshAfterResult() async {
        await loadInitial()
    }

    func loadMore() async {
        guard hasMore, !isLoadingMore, !isLoadingList else {
            return
        }
        guard let cursor = nextCursor, !cursor.isEmpty else {
            hasMore = false
            return
        }
        isLoadingMore = true
        defer { isLoadingMore = false }
        do {
            let page = try await service.listReadings(
                kind: .tarot,
                cursor: cursor,
                limit: 30
            )
            upsert(page.items)
            nextCursor = page.nextCursor
            hasMore = page.hasMore
        } catch let error as AppError where error == .invalidCursor {
            await reloadFromFirstPage()
        } catch {
            // Keep already loaded rows.
        }
    }

    func submit(_ request: WizardTarotRequest) async -> WizardPeachSubmitOutcome {
        for _ in 0..<3 {
            do {
                let reading = try await service.createTarot(
                    clientID: request.clientID,
                    question: request.question
                )
                remember(reading, request: request)
                isInFlight = false
                activeRequest = nil
                reusableRejection = nil
                if abandonedClientIDs.remove(request.clientID) != nil {
                    return .abandoned
                }
                return .succeeded(reading.id)
            } catch let error as AppError {
                if error == .idempotencyInProgress {
                    try? await Task.sleep(for: .milliseconds(500))
                    continue
                }
                let failure = WizardWaitingFailure.classify(error)
                switch failure {
                case .conflict:
                    clearActiveAfterConflict()
                case .notFound:
                    clearActiveAfterNotFound()
                case .moderation:
                    reusableRejection = request
                    isInFlight = false
                    activeRequest = nil
                default:
                    break
                }
                return .failed(failure)
            } catch {
                return .failed(.connection)
            }
        }
        return .failed(.connection)
    }

    func loadDetail(id: UUID) async throws -> WizardTarotReading {
        if let cached = cachedReading(id: id) {
            return cached
        }
        let detail = try await service.readingDetail(id: id, kind: .tarot)
        guard case let .tarot(reading) = detail else {
            throw AppError.decoding
        }
        cachedReadings[reading.id] = reading
        return reading
    }

    private func clientIDForCurrentQuestion() -> UUID {
        guard let reusableRejection,
              let question = submittedQuestion(),
              reusableRejection.question == question
        else {
            return UUID()
        }
        return reusableRejection.clientID
    }

    private func reloadFromFirstPage() async {
        nextCursor = nil
        hasMore = false
        do {
            let page = try await service.listReadings(
                kind: .tarot,
                cursor: nil,
                limit: 30
            )
            items = page.items
            nextCursor = page.nextCursor
            hasMore = page.hasMore
            listError = nil
        } catch let error as AppError {
            listError = error
        } catch {
            listError = .unknown(requestID: "")
        }
    }

    private func buildRequest(clientID: UUID) -> WizardTarotRequest? {
        guard let question = submittedQuestion() else {
            return nil
        }
        return WizardTarotRequest(clientID: clientID, question: question)
    }

    private func submittedQuestion() -> String? {
        guard WizardDivinationRules.isQuestionAcceptable(questionText) else {
            return nil
        }
        return WizardDivinationRules.trimmedQuestion(questionText)
    }

    private func remember(_ reading: WizardTarotReading, request: WizardTarotRequest) {
        cachedReadings[reading.id] = reading
        let item = WizardReadingListItem(
            id: reading.id,
            kind: .tarot,
            createdAt: reading.createdAt ?? Date(),
            summary: request.question
        )
        if let index = items.firstIndex(where: { $0.id == reading.id }) {
            items[index] = item
        } else {
            items.insert(item, at: 0)
        }
    }

    private func upsert(_ pageItems: [WizardReadingListItem]) {
        for item in pageItems {
            if let index = items.firstIndex(where: { $0.id == item.id }) {
                items[index] = item
            } else {
                items.append(item)
            }
        }
    }
}
