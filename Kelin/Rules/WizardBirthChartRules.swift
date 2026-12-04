import Foundation

enum WizardBirthChartRules {
    static let minYear = 1900
    static let maxYear = 2100

    static func parsedYear(_ text: String) -> Int? {
        guard let year = Int(text), (minYear...maxYear).contains(year) else {
            return nil
        }
        return year
    }

    static func parsedMonth(_ text: String) -> Int? {
        guard let month = Int(text), (1...12).contains(month) else {
            return nil
        }
        return month
    }

    static func parsedDay(_ text: String) -> Int? {
        guard let day = Int(text), (1...30).contains(day) else {
            return nil
        }
        return day
    }

    static func isValidSolar(year: Int, month: Int, day: Int) -> Bool {
        guard (minYear...maxYear).contains(year), (1...12).contains(month) else {
            return false
        }
        var components = DateComponents()
        components.calendar = Calendar(identifier: .gregorian)
        components.timeZone = chinaTimeZone
        components.year = year
        components.month = month
        components.day = day
        guard let date = components.date else {
            return false
        }
        let back = Calendar(identifier: .gregorian).dateComponents(in: chinaTimeZone, from: date)
        return back.year == year && back.month == month && back.day == day
    }

    static func isValidLunar(year: Int, month: Int, day: Int, leapMonth: Bool) -> Bool? {
        guard (minYear...maxYear).contains(year), (1...12).contains(month), (1...30).contains(day) else {
            return false
        }
        guard let date = lunarDate(year: year, month: month, day: day, leapMonth: leapMonth) else {
            return false
        }
        let back = chineseCalendar.dateComponents([.month, .day, .isLeapMonth], from: date)
        guard back.month == month, back.day == day, (back.isLeapMonth ?? false) == leapMonth else {
            return false
        }
        return true
    }

    static func hasLeapMonth(year: Int, month: Int) -> Bool? {
        guard (minYear...maxYear).contains(year), (1...12).contains(month) else {
            return false
        }
        guard lunarDate(year: year, month: month, day: 1, leapMonth: true) != nil else {
            return false
        }
        return true
    }

    static func isValidBirth(
        calendar: WizardChartCalendarType,
        year: Int,
        month: Int,
        day: Int,
        leapMonth: Bool
    ) -> Bool {
        switch calendar {
        case .solar:
            guard leapMonth == false else {
                return false
            }
            return isValidSolar(year: year, month: month, day: day)
        case .lunar:
            return isValidLunar(year: year, month: month, day: day, leapMonth: leapMonth) == true
        }
    }

    static func calendarGenderLine(calendar: String, leapMonth: Bool, gender: String) -> String {
        let calendarText: String
        switch calendar {
        case "lunar":
            calendarText = leapMonth ? String(localized: "阴历 · 闰月") : String(localized: "阴历")
        default:
            calendarText = String(localized: "阳历")
        }
        let genderText: String
        switch gender {
        case "male":
            genderText = String(localized: "男")
        case "female":
            genderText = String(localized: "女")
        default:
            genderText = gender
        }
        return "\(calendarText) · \(genderText)"
    }

    static func localMonthDayText(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.timeZone = .current
        formatter.dateFormat = "M月d日"
        return formatter.string(from: date)
    }

    static func displaySectionText(_ value: String) -> (text: String, isPlaceholder: Bool) {
        if value.isEmpty {
            return (String(localized: "这次没有写出来"), true)
        }
        return (value, false)
    }

    private static let chinaTimeZone = TimeZone(secondsFromGMT: 8 * 3600) ?? .gmt

    private static var chineseCalendar: Calendar {
        var calendar = Calendar(identifier: .chinese)
        calendar.timeZone = chinaTimeZone
        calendar.locale = Locale(identifier: "zh_CN")
        return calendar
    }

    private static func lunarDate(year: Int, month: Int, day: Int, leapMonth: Bool) -> Date? {
        guard let eraYear = chineseEraYear(forCivilYear: year) else {
            return nil
        }
        var components = DateComponents()
        components.calendar = chineseCalendar
        components.era = eraYear.era
        components.year = eraYear.year
        components.month = month
        components.day = day
        components.isLeapMonth = leapMonth
        guard let date = chineseCalendar.date(from: components) else {
            return nil
        }
        let back = chineseCalendar.dateComponents(
            [.era, .year, .month, .day, .isLeapMonth],
            from: date
        )
        guard back.era == eraYear.era,
              back.year == eraYear.year,
              back.month == month,
              back.day == day,
              (back.isLeapMonth ?? false) == leapMonth
        else {
            return nil
        }
        return date
    }

    private static func chineseEraYear(forCivilYear year: Int) -> (era: Int, year: Int)? {
        var components = DateComponents()
        components.calendar = Calendar(identifier: .gregorian)
        components.timeZone = chinaTimeZone
        components.year = year
        components.month = 6
        components.day = 15
        guard let date = components.date else {
            return nil
        }
        let back = chineseCalendar.dateComponents([.era, .year], from: date)
        guard let era = back.era, let chineseYear = back.year else {
            return nil
        }
        return (era, chineseYear)
    }
}

enum WizardPeachSubmitOutcome: Sendable {
    case succeeded(UUID)
    case abandoned
    case failed(WizardWaitingFailure)
}

enum WizardWaitingFailure: Equatable, Sendable {
    case chartOrCastFailed
    case drawFailed
    case connection
    case moderation
    case conflict
    case notFound

    static func classify(_ error: AppError) -> WizardWaitingFailure {
        switch error {
        case .chartFailed, .castFailed:
            return .chartOrCastFailed
        case .drawFailed:
            return .drawFailed
        case .moderationRejected:
            return .moderation
        case .idempotencyConflict:
            return .conflict
        case .notFound:
            return .notFound
        case .networkUnavailable, .timedOut, .rateLimited, .idempotencyInProgress, .unauthenticated:
            return .connection
        default:
            return .connection
        }
    }

    var message: String {
        switch self {
        case .chartOrCastFailed:
            String(localized: "这次没排出来")
        case .drawFailed:
            String(localized: "这次没抽出来")
        case .connection:
            String(localized: "连不上，再试一次")
        case .moderation:
            String(localized: "这句话不能发")
        case .conflict, .notFound:
            ""
        }
    }

    var showsRetry: Bool {
        switch self {
        case .chartOrCastFailed, .drawFailed, .connection:
            true
        case .moderation, .conflict, .notFound:
            false
        }
    }

    var retriesWithSameClientID: Bool {
        showsRetry
    }
}

enum WizardDivinationRules {
    static let questionLimit = 200

    static func trimmedQuestion(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func codePointCount(_ raw: String) -> Int {
        trimmedQuestion(raw).unicodeScalars.count
    }

    static func isQuestionAcceptable(_ raw: String) -> Bool {
        let count = codePointCount(raw)
        return count >= 1 && count <= questionLimit
    }

    static func digitsOnly(_ raw: String) -> String {
        String(raw.filter(\.isNumber).prefix(3))
    }

    static func parsedNumber(_ raw: String) -> Int? {
        guard !raw.isEmpty,
              raw.count <= 3,
              raw.allSatisfy(\.isNumber),
              let value = Int(raw),
              (1...999).contains(value)
        else {
            return nil
        }
        return value
    }

    static func movingLineTitle(_ line: Int) -> String {
        switch line {
        case 1: "动爻 一"
        case 2: "动爻 二"
        case 3: "动爻 三"
        case 4: "动爻 四"
        case 5: "动爻 五"
        case 6: "动爻 六"
        default: "动爻 \(line)"
        }
    }

    static func verseDisplay(_ verse: String) -> (text: String, isPlaceholder: Bool) {
        let display = WizardBirthChartRules.displaySectionText(verse)
        guard !display.isPlaceholder else {
            return display
        }
        return (breakingAfterFirstPeriod(display.text), false)
    }

    static func breakingAfterFirstPeriod(_ verse: String) -> String {
        guard let index = verse.firstIndex(of: "。") else {
            return verse
        }
        let next = verse.index(after: index)
        guard next < verse.endIndex else {
            return verse
        }
        var copy = verse
        copy.insert("\n", at: next)
        return copy
    }
}

enum WizardTarotRules {
    static func cardLine(_ card: WizardTarotCard) -> String {
        let position = positionTitle(card.position)
        let orientation = card.isReversed ? "逆位" : "正位"
        return "\(position)  \(card.name) · \(orientation)"
    }

    static func orderedCards(_ cards: [WizardTarotCard]) -> [WizardTarotCard] {
        let order = ["past", "present", "future"]
        return cards.sorted { lhs, rhs in
            let left = order.firstIndex(of: lhs.position) ?? order.count
            let right = order.firstIndex(of: rhs.position) ?? order.count
            return left < right
        }
    }

    private static func positionTitle(_ position: String) -> String {
        switch position {
        case "past":
            "过去"
        case "present":
            "现在"
        case "future":
            "未来"
        default:
            position
        }
    }
}
