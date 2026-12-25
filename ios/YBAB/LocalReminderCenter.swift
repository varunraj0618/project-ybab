import Foundation
import UserNotifications

enum LocalReminderCenter {
    static func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    static func reschedule(
        settings: ReminderSettings,
        lastFeedAt: Date?,
        napWindowStart: Date?,
        isSleeping: Bool,
        now: Date = Date()
    ) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [
            ReminderIdentifier.vitaminD,
            ReminderIdentifier.nextFeed,
            ReminderIdentifier.napWindow,
        ])
        let planned = ReminderMath.plannedReminders(
            settings: settings,
            lastFeedAt: lastFeedAt,
            napWindowStart: napWindowStart,
            isSleeping: isSleeping,
            now: now
        )
        for item in planned {
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.body
            content.sound = .default
            let trigger: UNNotificationTrigger
            if item.repeatsDaily, let hour = item.hour, let minute = item.minute {
                trigger = UNCalendarNotificationTrigger(
                    dateMatching: ReminderMath.vitaminDComponents(hour: hour, minute: minute),
                    repeats: true
                )
            } else if let fire = item.fireDate {
                let interval = max(1, fire.timeIntervalSince(now))
                trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            } else {
                continue
            }
            let request = UNNotificationRequest(identifier: item.identifier, content: content, trigger: trigger)
            try? await center.add(request)
        }
    }
}
