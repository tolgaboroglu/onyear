import Foundation
import SwiftData

@Model
final class YearlyGoal {
    @Attribute(.unique) var id: UUID
    var title: String
    var notes: String
    var year: Int
    var categoryRaw: String
    var kindRaw: String
    var isCompleted: Bool
    var currentValue: Int
    var targetValue: Int
    var unit: String
    var sortOrder: Int
    var createdAt: Date
    var completedAt: Date?
    var reminderRepeatRaw: String = GoalReminderRepeat.none.rawValue
    var reminderDate: Date? = nil
    var reminderIntervalHours: Int = 1

    init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        year: Int,
        category: GoalCategory = .personal,
        kind: GoalKind = .checklist,
        isCompleted: Bool = false,
        currentValue: Int = 0,
        targetValue: Int = 10,
        unit: String = "",
        sortOrder: Int = 0,
        createdAt: Date = Date(),
        completedAt: Date? = nil,
        reminderRepeat: GoalReminderRepeat = .none,
        reminderDate: Date? = nil,
        reminderIntervalHours: Int = 1
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.year = year
        self.categoryRaw = category.rawValue
        self.kindRaw = kind.rawValue
        let safeTarget = max(1, targetValue)
        self.targetValue = safeTarget
        let safeCurrent = max(0, currentValue)
        self.currentValue = safeCurrent
        self.unit = unit
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.reminderRepeatRaw = reminderRepeat.rawValue
        self.reminderDate = reminderDate
        self.reminderIntervalHours = max(1, min(12, reminderIntervalHours))
        if kind == .measurable {
            let done = safeCurrent >= safeTarget
            self.isCompleted = done
            self.completedAt = done ? (completedAt ?? Date()) : nil
        } else {
            self.isCompleted = isCompleted
            self.completedAt = isCompleted ? (completedAt ?? Date()) : nil
        }
    }

    var reminderRepeat: GoalReminderRepeat {
        get { GoalReminderRepeat(rawValue: reminderRepeatRaw) ?? .none }
        set { reminderRepeatRaw = newValue.rawValue }
    }

    var hasActiveReminder: Bool {
        reminderRepeat != .none
    }

    var formattedReminderSummary: String? {
        guard hasActiveReminder else { return nil }
        let locale = AppLanguage.current.locale
        let timeFormatter = DateFormatter()
        timeFormatter.locale = locale
        timeFormatter.dateFormat = "HH:mm"

        switch reminderRepeat {
        case .none:
            return nil
        case .once:
            guard let date = reminderDate else { return nil }
            let formatter = DateFormatter()
            formatter.locale = locale
            formatter.setLocalizedDateFormatFromTemplate("d MMM HH:mm")
            return formatter.string(from: date)
        case .hourly:
            let hours = max(1, min(12, reminderIntervalHours))
            return hours == 1
                ? L10n.string("reminder.badge.every_hour")
                : L10n.format("reminder.badge.every_n_hours", hours)
        case .daily:
            let time = timeFormatter.string(from: reminderDate ?? Date())
            return L10n.format("reminder.badge.daily", time)
        case .weekly:
            let date = reminderDate ?? Date()
            let dayFormatter = DateFormatter()
            dayFormatter.locale = locale
            dayFormatter.dateFormat = "EEE"
            let day = dayFormatter.string(from: date)
            let time = timeFormatter.string(from: date)
            return L10n.format("reminder.badge.weekly", day, time)
        case .monthly:
            let date = reminderDate ?? Date()
            let day = Calendar.current.component(.day, from: date)
            let time = timeFormatter.string(from: date)
            return L10n.format("reminder.badge.monthly", day, time)
        }
    }

    var category: GoalCategory {
        get { GoalCategory(rawValue: categoryRaw) ?? .personal }
        set { categoryRaw = newValue.rawValue }
    }

    var kind: GoalKind {
        get { GoalKind(rawValue: kindRaw) ?? .checklist }
        set { kindRaw = newValue.rawValue }
    }

    var effectiveIsCompleted: Bool {
        switch kind {
        case .checklist:
            return isCompleted
        case .measurable:
            return currentValue >= max(1, targetValue)
        }
    }

    var progress: Double {
        switch kind {
        case .checklist:
            return isCompleted ? 1.0 : 0.0
        case .measurable:
            let safeTarget = max(1, targetValue)
            return min(1.0, Double(max(0, currentValue)) / Double(safeTarget))
        }
    }

    var formattedProgressText: String {
        let trimmedUnit = unit.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedUnit.isEmpty {
            return "\(currentValue) / \(targetValue)"
        }
        return "\(currentValue) / \(targetValue) \(trimmedUnit)"
    }

    func toggleCompletion() {
        switch kind {
        case .checklist:
            isCompleted.toggle()
            completedAt = isCompleted ? Date() : nil
        case .measurable:
            if effectiveIsCompleted {
                currentValue = 0
                isCompleted = false
                completedAt = nil
            } else {
                currentValue = max(1, targetValue)
                isCompleted = true
                completedAt = Date()
            }
        }
    }

    func adjustProgress(by delta: Int) {
        guard kind == .measurable else { return }
        let safeTarget = max(1, targetValue)
        let updated = max(0, min(safeTarget, currentValue + delta))
        currentValue = updated
        let nowDone = updated >= safeTarget
        if nowDone && !isCompleted {
            completedAt = Date()
        } else if !nowDone {
            completedAt = nil
        }
        isCompleted = nowDone
    }

    func moveToNextYear() {
        year += 1
        if effectiveIsCompleted {
            isCompleted = false
            completedAt = nil
            if kind == .measurable {
                currentValue = 0
            }
        }
    }
}
