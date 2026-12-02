import UserNotifications
import XCTest
@testable import YearlyGoals

final class YearlyGoalTests: XCTestCase {
    func testChecklistGoalToggle() {
        let goal = YearlyGoal(title: "Run a marathon", year: 2027, category: .health, kind: .checklist)
        XCTAssertFalse(goal.effectiveIsCompleted)
        XCTAssertEqual(goal.progress, 0.0, accuracy: 0.001)

        goal.toggleCompletion()
        XCTAssertTrue(goal.effectiveIsCompleted)
        XCTAssertEqual(goal.progress, 1.0, accuracy: 0.001)
        XCTAssertNotNil(goal.completedAt)

        goal.toggleCompletion()
        XCTAssertFalse(goal.effectiveIsCompleted)
        XCTAssertEqual(goal.progress, 0.0, accuracy: 0.001)
        XCTAssertNil(goal.completedAt)
    }

    func testMeasurableGoalProgressAndCompletion() {
        let goal = YearlyGoal(
            title: "Read 12 books",
            year: 2027,
            category: .learning,
            kind: .measurable,
            currentValue: 0,
            targetValue: 12,
            unit: "books"
        )
        XCTAssertEqual(goal.formattedProgressText, "0 / 12 books")
        XCTAssertFalse(goal.effectiveIsCompleted)

        goal.adjustProgress(by: 6)
        XCTAssertEqual(goal.currentValue, 6)
        XCTAssertEqual(goal.progress, 0.5, accuracy: 0.001)
        XCTAssertFalse(goal.effectiveIsCompleted)

        goal.adjustProgress(by: 10) // clamps at targetValue
        XCTAssertEqual(goal.currentValue, 12)
        XCTAssertTrue(goal.effectiveIsCompleted)
        XCTAssertEqual(goal.progress, 1.0, accuracy: 0.001)

        goal.adjustProgress(by: -2)
        XCTAssertEqual(goal.currentValue, 10)
        XCTAssertFalse(goal.effectiveIsCompleted)
    }

    func testMoveToNextYearResetsCompletedGoal() {
        let goal = YearlyGoal(title: "Save emergency fund", year: 2027, category: .finance, kind: .checklist, isCompleted: true)
        goal.moveToNextYear()
        XCTAssertEqual(goal.year, 2028)
        XCTAssertFalse(goal.effectiveIsCompleted)
    }

    func testDefaultYearInDecemberTargetsUpcomingYear() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let dec2026 = calendar.date(from: DateComponents(year: 2026, month: 12, day: 2))!
        let jan2027 = calendar.date(from: DateComponents(year: 2027, month: 1, day: 15))!

        XCTAssertEqual(YearHelpers.defaultYear(for: dec2026, calendar: calendar), 2027)
        XCTAssertEqual(YearHelpers.defaultYear(for: jan2027, calendar: calendar), 2027)
    }

    func testBackupRoundTrip() throws {
        let original = [
            YearlyGoal(title: "Read 24 books", notes: "2 per month", year: 2027, category: .learning, kind: .measurable, currentValue: 4, targetValue: 24, unit: "books"),
            YearlyGoal(title: "Visit Japan", year: 2028, category: .travel, kind: .checklist, isCompleted: false)
        ]
        let doc = GoalBackupDocument(goals: original)
        let decoded = try GoalBackupDocument.decode(from: doc.data)
        XCTAssertEqual(decoded.count, 2)
        XCTAssertEqual(decoded[0].title, "Read 24 books")
        XCTAssertEqual(decoded[0].currentValue, 4)
        XCTAssertEqual(decoded[1].year, 2028)
    }

    func testLiveLanguageLocalizationENAndTR() {
        XCTAssertEqual(L10n.string("onboarding.next", language: .en), "Continue")
        XCTAssertEqual(L10n.string("onboarding.next", language: .tr), "İlerle")
        XCTAssertEqual(L10n.string("empty.add_first", language: .en), "Add Your First Goal")
        XCTAssertEqual(L10n.string("empty.add_first", language: .tr), "İlk Hedefini Ekle")
    }

    func testThemeMapsToCorrectUIUserInterfaceStyle() {
        XCTAssertEqual(AppTheme.system.userInterfaceStyle, .unspecified)
        XCTAssertEqual(AppTheme.light.userInterfaceStyle, .light)
        XCTAssertEqual(AppTheme.dark.userInterfaceStyle, .dark)
    }

    func testReminderTriggersForAllFrequencies() {
        let now = Date()
        let futureDate = now.addingTimeInterval(3600 * 5)

        let noneGoal = YearlyGoal(title: "No reminder", year: 2027)
        XCTAssertNil(ReminderManager.makeTrigger(for: noneGoal, now: now))

        let onceGoal = YearlyGoal(title: "Flight booking", year: 2027, reminderRepeat: .once, reminderDate: futureDate)
        let onceTrigger = ReminderManager.makeTrigger(for: onceGoal, now: now) as? UNCalendarNotificationTrigger
        XCTAssertNotNil(onceTrigger)
        XCTAssertEqual(onceTrigger?.repeats, false)

        let hourlyGoal = YearlyGoal(title: "Posture check", year: 2027, reminderRepeat: .hourly, reminderIntervalHours: 3)
        let hourlyTrigger = ReminderManager.makeTrigger(for: hourlyGoal, now: now) as? UNTimeIntervalNotificationTrigger
        XCTAssertEqual(hourlyTrigger?.timeInterval, 3 * 3600)
        XCTAssertEqual(hourlyTrigger?.repeats, true)

        let dailyGoal = YearlyGoal(title: "Read", year: 2027, reminderRepeat: .daily, reminderDate: futureDate)
        let dailyTrigger = ReminderManager.makeTrigger(for: dailyGoal, now: now) as? UNCalendarNotificationTrigger
        XCTAssertEqual(dailyTrigger?.repeats, true)
        XCTAssertNotNil(dailyTrigger?.dateComponents.hour)

        let weeklyGoal = YearlyGoal(title: "Review", year: 2027, reminderRepeat: .weekly, reminderDate: futureDate)
        let weeklyTrigger = ReminderManager.makeTrigger(for: weeklyGoal, now: now) as? UNCalendarNotificationTrigger
        XCTAssertEqual(weeklyTrigger?.repeats, true)
        XCTAssertNotNil(weeklyTrigger?.dateComponents.weekday)

        let monthlyGoal = YearlyGoal(title: "Savings", year: 2027, reminderRepeat: .monthly, reminderDate: futureDate)
        let monthlyTrigger = ReminderManager.makeTrigger(for: monthlyGoal, now: now) as? UNCalendarNotificationTrigger
        XCTAssertEqual(monthlyTrigger?.repeats, true)
        XCTAssertNotNil(monthlyTrigger?.dateComponents.day)
    }

    func testSavedYearsStoreRoundTrip() {
        let encoded = SavedYearsStore.encode([2035, 2030, 2032, 1990, 2200])
        XCTAssertEqual(encoded, "2030,2032,2035")
        let decoded = SavedYearsStore.parse(encoded)
        XCTAssertEqual(decoded, Set([2030, 2032, 2035]))
    }
}
