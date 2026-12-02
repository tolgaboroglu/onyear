import Foundation
import UserNotifications

final class NotificationForegroundDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationForegroundDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

enum ReminderManager {
    private static let identifierPrefix = "onyear.goal."

    static func notificationIdentifier(for goalID: UUID) -> String {
        "\(identifierPrefix)\(goalID.uuidString)"
    }

    static func configureDelegate() {
        UNUserNotificationCenter.current().delegate = NotificationForegroundDelegate.shared
    }

    static func authorizationStatus() async -> UNAuthorizationStatus {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus
    }

    @discardableResult
    static func requestAuthorizationIfNeeded() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        case .denied:
            return false
        @unknown default:
            return false
        }
    }

    static func cancelReminder(for goalID: UUID) {
        let id = notificationIdentifier(for: goalID)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    static func syncReminder(for goal: YearlyGoal) {
        let id = notificationIdentifier(for: goal.id)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])

        guard goal.hasActiveReminder, !goal.effectiveIsCompleted else { return }
        guard let trigger = makeTrigger(for: goal) else { return }

        let content = UNMutableNotificationContent()
        content.title = "Onyear · \(goal.year)"
        if goal.kind == .measurable {
            content.body = "\(goal.title) (\(goal.formattedProgressText))"
        } else {
            content.body = goal.title
        }
        content.sound = .default

        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        Task {
            let granted = await requestAuthorizationIfNeeded()
            guard granted else { return }
            try? await center.add(request)
        }
    }

    static func makeTrigger(for goal: YearlyGoal, now: Date = Date(), calendar: Calendar = .current) -> UNNotificationTrigger? {
        let repeatType = goal.reminderRepeat
        let referenceDate = goal.reminderDate ?? now

        switch repeatType {
        case .none:
            return nil
        case .once:
            guard referenceDate > now else { return nil }
            let comps = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: referenceDate)
            return UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        case .hourly:
            let hours = max(1, min(12, goal.reminderIntervalHours))
            return UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(hours * 3600), repeats: true)
        case .daily:
            let comps = calendar.dateComponents([.hour, .minute], from: referenceDate)
            return UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        case .weekly:
            let comps = calendar.dateComponents([.weekday, .hour, .minute], from: referenceDate)
            return UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        case .monthly:
            let comps = calendar.dateComponents([.day, .hour, .minute], from: referenceDate)
            return UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        }
    }
}
