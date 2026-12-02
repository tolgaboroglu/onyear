import Foundation

enum GoalReminderRepeat: String, CaseIterable, Codable, Identifiable {
    case none
    case once
    case hourly
    case daily
    case weekly
    case monthly

    var id: String { rawValue }

    static var activeCases: [GoalReminderRepeat] {
        [.once, .hourly, .daily, .weekly, .monthly]
    }

    var localizedTitle: String {
        switch self {
        case .none: return L10n.string("reminder.repeat.none")
        case .once: return L10n.string("reminder.repeat.once")
        case .hourly: return L10n.string("reminder.repeat.hourly")
        case .daily: return L10n.string("reminder.repeat.daily")
        case .weekly: return L10n.string("reminder.repeat.weekly")
        case .monthly: return L10n.string("reminder.repeat.monthly")
        }
    }
}
