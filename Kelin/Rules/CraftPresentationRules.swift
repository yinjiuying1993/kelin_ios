import Foundation

enum CraftPresentationRules {
    static let redeemThresholdPoints = 1000

    static func parseCraftID(_ raw: String) -> UUID? {
        if let id = UUID(uuidString: raw) {
            return id
        }
        return UUID(uuidString: raw.uppercased())
    }

    static func redeemGap(totalPoints: Int) -> Int {
        max(0, redeemThresholdPoints - totalPoints)
    }

    static func treasury(totalPoints: Int) -> CraftTreasury {
        CraftTreasury(
            points: totalPoints,
            redeemThreshold: redeemThresholdPoints,
            redeemGap: redeemGap(totalPoints: totalPoints)
        )
    }

    static func lastTaughtLabel(
        updatedAt: Date,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> String {
        let interval = now.timeIntervalSince(updatedAt)
        if interval < 60 {
            return String(localized: "刚刚")
        }
        if interval < 3600 {
            let minutes = max(1, Int(interval / 60))
            return String(localized: "\(minutes) 分钟前")
        }
        if calendar.isDateInToday(updatedAt) {
            return updatedAt.formatted(
                Date.FormatStyle(date: .omitted, time: .shortened)
                    .locale(Locale(identifier: "zh_CN"))
            )
        }
        if calendar.isDateInYesterday(updatedAt) {
            return String(localized: "昨天") + updatedAt.formatted(
                Date.FormatStyle(date: .omitted, time: .shortened)
                    .locale(Locale(identifier: "zh_CN"))
            )
        }
        let dayDelta = calendar.dateComponents([.day], from: calendar.startOfDay(for: updatedAt), to: calendar.startOfDay(for: now)).day ?? 0
        if dayDelta < 7 {
            return String(localized: "\(dayDelta) 天前")
        }
        return updatedAt.formatted(
            Date.FormatStyle(date: .numeric, time: .omitted)
                .locale(Locale(identifier: "zh_CN"))
        )
    }
}
