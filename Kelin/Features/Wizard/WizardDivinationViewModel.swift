import Foundation

@MainActor
@Observable
final class WizardDivinationViewModel {
    var firstText = ""
    var secondText = ""
    var questionText = ""

    private(set) var items: [WizardReadingListItem] = []
    private(set) var hasMore = false
    private(set) var isLoadingList = false
    private(set) var isLoadingMore = false
    private(set) var listError: AppError?
    private(set) var isInFlight = false

    private let service: any WizardRemoteService
    private var nextCursor: String?
    private var activeRequest: WizardDivinationRequest?
    private var reusableRejection: WizardDivinationRequest?
    private var abandonedClientIDs: Set<UUID> = []
    private var cachedReadings: [UUID: WizardDivinationReading] = [:]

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

    func prepareSubmission() -> WizardDivinationRequest? {
        guard !isInFlight else {
            return nil
        }
        let clientID = clientIDForCurrentBody()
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

    func cachedReading(id: UUID) -> WizardDivinationReading? {
        cachedReadings[id]
    }

    func loadInitial() async {
        isLoadingList = true
        listError = nil
        defer { isLoadingList = false }
        do {
            let page = try await service.listReadings(
                kind: .divination,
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
                kind: .divination,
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

    func submit(_ request: WizardDivinationRequest) async -> WizardPeachSubmitOutcome {
        for _ in 0..<3 {
            do {
                let reading = try await service.createDivination(
                    clientID: request.clientID,
                    numbers: request.numbers,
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

    func loadDetail(id: UUID) async throws -> WizardDivinationReading {
        if let cached = cachedReading(id: id) {
            return cached
        }
        let detail = try await service.readingDetail(id: id, kind: .divination)
        guard case let .divination(reading) = detail else {
            throw AppError.decoding
        }
        cachedReadings[reading.id] = reading
        return reading
    }

    private func clientIDForCurrentBody() -> UUID {
        guard let reusableRejection,
              let numbers = parsedNumbers(),
              let question = submittedQuestion(),
              reusableRejection.numbers == numbers,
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
                kind: .divination,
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

    private func buildRequest(clientID: UUID) -> WizardDivinationRequest? {
        guard let numbers = parsedNumbers(), let question = submittedQuestion() else {
            return nil
        }
        return WizardDivinationRequest(
            clientID: clientID,
            numbers: numbers,
            question: question
        )
    }

    private func parsedNumbers() -> [Int]? {
        guard let first = WizardDivinationRules.parsedNumber(firstText),
              let second = WizardDivinationRules.parsedNumber(secondText)
        else {
            return nil
        }
        return [first, second]
    }

    private func submittedQuestion() -> String? {
        guard WizardDivinationRules.isQuestionAcceptable(questionText) else {
            return nil
        }
        return WizardDivinationRules.trimmedQuestion(questionText)
    }

    private func remember(_ reading: WizardDivinationReading, request: WizardDivinationRequest) {
        cachedReadings[reading.id] = reading
        let item = WizardReadingListItem(
            id: reading.id,
            kind: .divination,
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
