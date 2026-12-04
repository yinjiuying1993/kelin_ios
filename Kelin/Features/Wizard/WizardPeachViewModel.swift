import Foundation

@MainActor
@Observable
final class WizardPeachViewModel {
    var yearText = ""
    var monthText = ""
    var dayText = ""
    var calendarType: WizardChartCalendarType?
    var gender: WizardChartGender?
    var hour: Int?
    var isLeapMonth = false

    private(set) var items: [WizardReadingListItem] = []
    private(set) var hasMore = false
    private(set) var isLoadingList = false
    private(set) var isLoadingMore = false
    private(set) var listError: AppError?
    private(set) var isInFlight = false
    private(set) var latestReading: WizardPeachBlossomReading?
    private(set) var latestZiweiReading: WizardZiweiReading?

    let readingKind: WizardReadingKind
    private let service: any WizardRemoteService
    private var nextCursor: String?
    private var activeRequest: WizardBirthChartRequest?
    private var abandonedClientIDs: Set<UUID> = []
    private var cachedReadings: [UUID: WizardPeachBlossomReading] = [:]
    private var cachedZiweiReadings: [UUID: WizardZiweiReading] = [:]

    init(service: any WizardRemoteService, kind: WizardReadingKind = .peachBlossom) {
        self.service = service
        self.readingKind = kind
    }

    var leapMonthAvailable: Bool {
        guard calendarType == .lunar,
              let year = WizardBirthChartRules.parsedYear(yearText),
              let month = WizardBirthChartRules.parsedMonth(monthText)
        else {
            return false
        }
        return WizardBirthChartRules.hasLeapMonth(year: year, month: month) == true
    }

    var canStart: Bool {
        !isInFlight && buildRequest(clientID: UUID()) != nil
    }

    func onCalendarChanged(_ value: WizardChartCalendarType) {
        calendarType = value
        if value == .solar || !leapMonthAvailable {
            isLeapMonth = false
        }
    }

    func onYearOrMonthChanged() {
        if calendarType == .solar || !leapMonthAvailable {
            isLeapMonth = false
        }
    }

    func prepareSubmission() -> WizardBirthChartRequest? {
        guard !isInFlight else {
            return nil
        }
        let clientID = UUID()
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
    }

    func clearActiveAfterNotFound() {
        activeRequest = nil
        isInFlight = false
    }

    func cachedReading(id: UUID) -> WizardPeachBlossomReading? {
        cachedReadings[id] ?? (latestReading?.id == id ? latestReading : nil)
    }

    func cachedZiweiReading(id: UUID) -> WizardZiweiReading? {
        cachedZiweiReadings[id] ?? (latestZiweiReading?.id == id ? latestZiweiReading : nil)
    }

    func loadInitial() async {
        isLoadingList = true
        listError = nil
        defer { isLoadingList = false }
        do {
            let page = try await service.listReadings(
                kind: readingKind,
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
                kind: readingKind,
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

    func submit(_ request: WizardBirthChartRequest) async -> WizardPeachSubmitOutcome {
        for _ in 0..<3 {
            do {
                let readingID = try await createReading(request)
                isInFlight = false
                activeRequest = nil
                if abandonedClientIDs.remove(request.clientID) != nil {
                    return .abandoned
                }
                return .succeeded(readingID)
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

    func loadDetail(id: UUID) async throws -> WizardPeachBlossomReading {
        if let cached = cachedReading(id: id) {
            return cached
        }
        let detail = try await service.readingDetail(id: id, kind: readingKind)
        guard case let .peachBlossom(reading) = detail else {
            throw AppError.decoding
        }
        cachedReadings[reading.id] = reading
        latestReading = reading
        return reading
    }

    func loadZiweiDetail(id: UUID) async throws -> WizardZiweiReading {
        if let cached = cachedZiweiReading(id: id) {
            return cached
        }
        let detail = try await service.readingDetail(id: id, kind: .ziwei)
        guard case let .ziwei(reading) = detail else {
            throw AppError.decoding
        }
        cachedZiweiReadings[reading.id] = reading
        latestZiweiReading = reading
        return reading
    }

    private func createReading(_ request: WizardBirthChartRequest) async throws -> UUID {
        switch readingKind {
        case .peachBlossom:
            let reading = try await service.createPeachBlossom(request)
            remember(reading, request: request)
            return reading.id
        case .ziwei:
            let reading = try await service.createZiwei(request)
            rememberZiwei(reading, request: request)
            return reading.id
        case .divination, .tarot:
            throw AppError.decoding
        }
    }

    private func reloadFromFirstPage() async {
        nextCursor = nil
        hasMore = false
        do {
            let page = try await service.listReadings(
                kind: readingKind,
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

    private func buildRequest(clientID: UUID) -> WizardBirthChartRequest? {
        guard let calendarType,
              let gender,
              let hour,
              (0...23).contains(hour),
              let year = WizardBirthChartRules.parsedYear(yearText),
              let month = WizardBirthChartRules.parsedMonth(monthText),
              let day = Int(dayText), day >= 1
        else {
            return nil
        }
        let leap = calendarType == .lunar && isLeapMonth && leapMonthAvailable
        guard WizardBirthChartRules.isValidBirth(
            calendar: calendarType,
            year: year,
            month: month,
            day: day,
            leapMonth: leap
        ) else {
            return nil
        }
        return WizardBirthChartRequest(
            clientID: clientID,
            calendar: calendarType.rawValue,
            year: year,
            month: month,
            day: day,
            hour: hour,
            leapMonth: leap,
            gender: gender.rawValue
        )
    }

    private func remember(_ reading: WizardPeachBlossomReading, request: WizardBirthChartRequest) {
        cachedReadings[reading.id] = reading
        latestReading = reading
        let item = WizardReadingListItem(
            id: reading.id,
            kind: readingKind,
            createdAt: reading.createdAt ?? Date(),
            summary: Self.summary(for: request)
        )
        if let index = items.firstIndex(where: { $0.id == reading.id }) {
            items[index] = item
        } else {
            items.insert(item, at: 0)
        }
    }

    private func rememberZiwei(_ reading: WizardZiweiReading, request: WizardBirthChartRequest) {
        cachedZiweiReadings[reading.id] = reading
        latestZiweiReading = reading
        let item = WizardReadingListItem(
            id: reading.id,
            kind: .ziwei,
            createdAt: reading.createdAt ?? Date(),
            summary: Self.summary(for: request)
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

    private static func summary(for request: WizardBirthChartRequest) -> String {
        switch request.calendar {
        case "lunar":
            if request.leapMonth {
                return "阴历 \(request.year)-闰\(request.month)-\(String(format: "%02d", request.day)) \(request.hour)时"
            }
            return "阴历 \(request.year)-\(String(format: "%02d", request.month))-\(String(format: "%02d", request.day)) \(request.hour)时"
        default:
            return "阳历 \(request.year)-\(String(format: "%02d", request.month))-\(String(format: "%02d", request.day)) \(request.hour)时"
        }
    }
}
