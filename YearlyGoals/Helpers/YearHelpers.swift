import Foundation

enum YearHelpers {
    /// Returns the default active year.
    /// In December, defaults to the upcoming year (e.g., Dec 2026 -> 2027) so planning ahead feels immediate.
    static func defaultYear(for date: Date = Date(), calendar: Calendar = .current) -> Int {
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        return month == 12 ? year + 1 : year
    }

    static func currentCalendarYear(for date: Date = Date(), calendar: Calendar = .current) -> Int {
        calendar.component(.year, from: date)
    }

    static func yearStatusSummary(for year: Int, now: Date = Date(), calendar: Calendar = .current) -> String {
        let currentYear = calendar.component(.year, from: now)
        let startOfToday = calendar.startOfDay(for: now)

        if year > currentYear {
            var comps = DateComponents()
            comps.year = year
            comps.month = 1
            comps.day = 1
            if let startOfTarget = calendar.date(from: comps),
               let days = calendar.dateComponents([.day], from: startOfToday, to: startOfTarget).day,
               days > 0 {
                return L10n.format("year.status.upcoming_days", String(year), days)
            }
            return L10n.string("year.status.upcoming")
        }

        if year < currentYear {
            return L10n.string("year.status.past")
        }

        var startComps = DateComponents(year: year, month: 1, day: 1)
        var nextYearComps = DateComponents(year: year + 1, month: 1, day: 1)
        startComps.calendar = calendar
        nextYearComps.calendar = calendar

        guard let startOfYear = calendar.date(from: startComps),
              let startOfNextYear = calendar.date(from: nextYearComps),
              let totalDays = calendar.dateComponents([.day], from: startOfYear, to: startOfNextYear).day,
              let daysLeft = calendar.dateComponents([.day], from: startOfToday, to: startOfNextYear).day,
              totalDays > 0 else {
            return L10n.string("year.status.current")
        }

        let elapsedDays = max(0, totalDays - daysLeft)
        let percent = Int((Double(elapsedDays) / Double(totalDays) * 100.0).rounded())
        return L10n.format("year.status.current_progress", percent, max(0, daysLeft))
    }
}
