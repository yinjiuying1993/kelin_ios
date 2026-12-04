import XCTest
@testable import Kelin

final class WizardBirthChartRulesTests: XCTestCase {
    func testSolarRejectsImpossibleDayAndAcceptsRealDay() {
        XCTAssertTrue(WizardBirthChartRules.isValidSolar(year: 1998, month: 3, day: 21))
        XCTAssertFalse(WizardBirthChartRules.isValidSolar(year: 1998, month: 2, day: 30))
        XCTAssertFalse(WizardBirthChartRules.isValidSolar(year: 1899, month: 3, day: 21))
    }

    func testSolarBirthRejectsLeapMonthFlag() {
        XCTAssertFalse(
            WizardBirthChartRules.isValidBirth(
                calendar: .solar,
                year: 1998,
                month: 3,
                day: 21,
                leapMonth: true
            )
        )
    }

    func testLunarLeapMonthDetectionForKnownYear() {
        // 2020 农历四月有闰月。
        XCTAssertEqual(WizardBirthChartRules.hasLeapMonth(year: 2020, month: 4), true)
        XCTAssertEqual(WizardBirthChartRules.hasLeapMonth(year: 1998, month: 3), false)
    }

    func testWaitingFailureClassification() {
        XCTAssertEqual(WizardWaitingFailure.classify(.chartFailed), .chartOrCastFailed)
        XCTAssertEqual(WizardWaitingFailure.classify(.castFailed), .chartOrCastFailed)
        XCTAssertEqual(WizardWaitingFailure.classify(.drawFailed), .drawFailed)
        XCTAssertEqual(WizardWaitingFailure.classify(.moderationRejected), .moderation)
        XCTAssertEqual(WizardWaitingFailure.classify(.idempotencyConflict), .conflict)
        XCTAssertEqual(WizardWaitingFailure.classify(.notFound), .notFound)
        XCTAssertEqual(WizardWaitingFailure.classify(.timedOut), .connection)
        XCTAssertEqual(WizardWaitingFailure.classify(.rateLimited), .connection)
        XCTAssertTrue(WizardWaitingFailure.chartOrCastFailed.showsRetry)
        XCTAssertFalse(WizardWaitingFailure.moderation.showsRetry)
        XCTAssertEqual(WizardWaitingFailure.chartOrCastFailed.message, String(localized: "这次没排出来"))
        XCTAssertEqual(WizardWaitingFailure.drawFailed.message, String(localized: "这次没抽出来"))
        XCTAssertEqual(WizardWaitingFailure.connection.message, String(localized: "连不上，再试一次"))
    }

    func testCalendarGenderLine() {
        XCTAssertEqual(
            WizardBirthChartRules.calendarGenderLine(calendar: "solar", leapMonth: false, gender: "female"),
            "阳历 · 女"
        )
        XCTAssertEqual(
            WizardBirthChartRules.calendarGenderLine(calendar: "lunar", leapMonth: true, gender: "male"),
            "阴历 · 闰月 · 男"
        )
    }

    func testEmptySectionUsesPlaceholder() {
        let empty = WizardBirthChartRules.displaySectionText("")
        XCTAssertTrue(empty.isPlaceholder)
        XCTAssertEqual(empty.text, String(localized: "这次没有写出来"))
        let filled = WizardBirthChartRules.displaySectionText("正文")
        XCTAssertFalse(filled.isPlaceholder)
        XCTAssertEqual(filled.text, "正文")
    }

    func testQuestionCountUsesUnicodeScalarsAfterTrim() {
        XCTAssertEqual(WizardDivinationRules.codePointCount("  问一下  "), 3)
        XCTAssertEqual(WizardDivinationRules.codePointCount("e\u{0301}"), 2)
        XCTAssertFalse(WizardDivinationRules.isQuestionAcceptable("   "))
        XCTAssertFalse(WizardDivinationRules.isQuestionAcceptable(String(repeating: "问", count: 201)))
        XCTAssertTrue(WizardDivinationRules.isQuestionAcceptable(String(repeating: "问", count: 200)))
        XCTAssertEqual(WizardDivinationRules.digitsOnly("12a9999"), "129")
        XCTAssertNil(WizardDivinationRules.parsedNumber("0"))
        XCTAssertNil(WizardDivinationRules.parsedNumber("1000"))
        XCTAssertEqual(WizardDivinationRules.parsedNumber("8"), 8)
        XCTAssertEqual(WizardDivinationRules.parsedNumber("999"), 999)
    }

    func testVerseBreaksAfterFirstPeriodWithoutChangingMarks() {
        let verse = "坤厚载物守初心，龙战归真道自生。剥极必复春阳动，行止由心万事亨。"
        let shown = WizardDivinationRules.verseDisplay(verse)
        XCTAssertFalse(shown.isPlaceholder)
        XCTAssertEqual(shown.text, "坤厚载物守初心，龙战归真道自生。\n剥极必复春阳动，行止由心万事亨。")
        let empty = WizardDivinationRules.verseDisplay("")
        XCTAssertTrue(empty.isPlaceholder)
        XCTAssertEqual(WizardDivinationRules.movingLineTitle(1), "动爻 一")
        XCTAssertEqual(WizardDivinationRules.movingLineTitle(6), "动爻 六")
    }

    func testTarotCardLineKeepsServerName() {
        let reversed = WizardTarotCard(position: "present", name: "圣杯Ace", isReversed: true)
        XCTAssertEqual(WizardTarotRules.cardLine(reversed), "现在  圣杯Ace · 逆位")
        let upright = WizardTarotCard(position: "future", name: "太阳", isReversed: false)
        XCTAssertEqual(WizardTarotRules.cardLine(upright), "未来  太阳 · 正位")
        let ordered = WizardTarotRules.orderedCards([
            WizardTarotCard(position: "future", name: "太阳", isReversed: false),
            WizardTarotCard(position: "past", name: "愚者", isReversed: false),
            reversed
        ])
        XCTAssertEqual(ordered.map(\.name), ["愚者", "圣杯Ace", "太阳"])
        XCTAssertTrue(WizardWaitingFailure.drawFailed.showsRetry)
        XCTAssertEqual(WizardWaitingFailure.drawFailed.message, String(localized: "这次没抽出来"))
        let emptyPast = WizardBirthChartRules.displaySectionText("")
        let present = WizardBirthChartRules.displaySectionText("现在这段")
        XCTAssertTrue(emptyPast.isPlaceholder)
        XCTAssertEqual(present.text, "现在这段")
    }
}

@MainActor
final class WizardDivinationViewModelTests: XCTestCase {
    func testRejectedBodyKeepsClientIDUntilQuestionOrNumbersChange() async {
        let service = DivinationScriptedService()
        await service.setError(.moderationRejected)
        let model = WizardDivinationViewModel(service: service)
        model.firstText = "8"
        model.secondText = "16"
        model.questionText = "  问一下  "

        let first = model.prepareSubmission()
        guard case let .failed(failure) = await model.submit(first!) else {
            return XCTFail("expected moderation failure")
        }
        XCTAssertEqual(failure, .moderation)
        XCTAssertFalse(failure.showsRetry)

        let same = model.prepareSubmission()
        XCTAssertEqual(same?.clientID, first?.clientID)
        XCTAssertEqual(same?.numbers, [8, 16])
        XCTAssertEqual(same?.question, "问一下")
        _ = await model.submit(same!)

        model.questionText = "换一个问题"
        let changedQuestion = model.prepareSubmission()
        XCTAssertNotEqual(changedQuestion?.clientID, first?.clientID)
        _ = await model.submit(changedQuestion!)

        model.secondText = "17"
        let changedNumber = model.prepareSubmission()
        XCTAssertNotEqual(changedNumber?.clientID, changedQuestion?.clientID)
        XCTAssertEqual(changedNumber?.numbers, [8, 17])
    }

    func testOverLimitQuestionDoesNotSubmit() {
        let model = WizardDivinationViewModel(service: DivinationScriptedService())
        model.firstText = "8"
        model.secondText = "16"
        model.questionText = String(repeating: "问", count: 201)
        XCTAssertTrue(model.questionOverLimit)
        XCTAssertFalse(model.canStart)
        XCTAssertNil(model.prepareSubmission())
        XCTAssertEqual(model.questionText.count, 201)
    }
}

private actor DivinationScriptedService: WizardRemoteService {
    private var error: AppError = .moderationRejected

    func setError(_ error: AppError) {
        self.error = error
    }

    func createPeachBlossom(_ request: WizardBirthChartRequest) async throws -> WizardPeachBlossomReading {
        _ = request
        throw AppError.notFound
    }

    func createZiwei(_ request: WizardBirthChartRequest) async throws -> WizardZiweiReading {
        _ = request
        throw AppError.notFound
    }

    func createDivination(
        clientID: UUID,
        numbers: [Int],
        question: String
    ) async throws -> WizardDivinationReading {
        _ = clientID
        _ = numbers
        _ = question
        throw error
    }

    func createTarot(clientID: UUID, question: String) async throws -> WizardTarotReading {
        _ = clientID
        _ = question
        throw AppError.notFound
    }

    func listReadings(
        kind: WizardReadingKind,
        cursor: String?,
        limit: Int
    ) async throws -> WizardReadingListPage {
        _ = kind
        _ = cursor
        _ = limit
        return WizardReadingListPage(items: [], nextCursor: nil, hasMore: false)
    }

    func readingDetail(
        id: UUID,
        kind: WizardReadingKind
    ) async throws -> WizardReadingDetail {
        _ = id
        _ = kind
        throw AppError.notFound
    }
}

@MainActor
final class WizardTarotViewModelTests: XCTestCase {
    func testChangedQuestionUsesNewClientID() async {
        let service = TarotScriptedService()
        await service.setError(.moderationRejected)
        let model = WizardTarotViewModel(service: service)
        model.questionText = "  问一下  "

        let first = model.prepareSubmission()
        guard case let .failed(failure) = await model.submit(first!) else {
            return XCTFail("expected moderation failure")
        }
        XCTAssertEqual(failure, .moderation)
        XCTAssertFalse(failure.showsRetry)

        let same = model.prepareSubmission()
        XCTAssertEqual(same?.clientID, first?.clientID)
        XCTAssertEqual(same?.question, "问一下")
        _ = await model.submit(same!)

        model.questionText = "换一个问题"
        let changed = model.prepareSubmission()
        XCTAssertNotEqual(changed?.clientID, first?.clientID)
        _ = await model.submit(changed!)
        let calls = await service.questions
        XCTAssertEqual(calls, ["问一下", "问一下", "换一个问题"])
    }

    func testDrawFailureKeepsTheSubmittedClientID() async {
        let service = TarotScriptedService()
        await service.setError(.drawFailed)
        let model = WizardTarotViewModel(service: service)
        model.questionText = "问一下"
        let request = model.prepareSubmission()
        guard case let .failed(failure) = await model.submit(request!) else {
            return XCTFail("expected draw failure")
        }
        XCTAssertEqual(failure, .drawFailed)
        XCTAssertTrue(failure.showsRetry)
        guard case let .failed(again) = await model.submit(request!) else {
            return XCTFail("expected the same request to fail again")
        }
        XCTAssertEqual(again, .drawFailed)
        let ids = await service.clientIDs
        XCTAssertEqual(ids, [request!.clientID, request!.clientID])
    }
}

private actor TarotScriptedService: WizardRemoteService {
    private var error: AppError = .drawFailed
    private(set) var questions: [String] = []
    private(set) var clientIDs: [UUID] = []

    func setError(_ error: AppError) {
        self.error = error
    }

    func createPeachBlossom(_ request: WizardBirthChartRequest) async throws -> WizardPeachBlossomReading {
        _ = request
        throw AppError.notFound
    }

    func createZiwei(_ request: WizardBirthChartRequest) async throws -> WizardZiweiReading {
        _ = request
        throw AppError.notFound
    }

    func createDivination(
        clientID: UUID,
        numbers: [Int],
        question: String
    ) async throws -> WizardDivinationReading {
        _ = clientID
        _ = numbers
        _ = question
        throw AppError.notFound
    }

    func createTarot(clientID: UUID, question: String) async throws -> WizardTarotReading {
        clientIDs.append(clientID)
        questions.append(question)
        throw error
    }

    func listReadings(
        kind: WizardReadingKind,
        cursor: String?,
        limit: Int
    ) async throws -> WizardReadingListPage {
        _ = kind
        _ = cursor
        _ = limit
        return WizardReadingListPage(items: [], nextCursor: nil, hasMore: false)
    }

    func readingDetail(
        id: UUID,
        kind: WizardReadingKind
    ) async throws -> WizardReadingDetail {
        _ = id
        _ = kind
        throw AppError.notFound
    }
}
