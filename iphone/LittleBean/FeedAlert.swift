import UserNotifications

/// The "minutes since the last feed started" reminder. There is only ever one pending.
final class FeedAlert: NSObject, UNUserNotificationCenterDelegate {
    private let center = UNUserNotificationCenter.current()
    private let id = "after-feed"

    override init() {
        super.init()
        center.delegate = self
    }

    /// Pass nil to cancel.
    func schedule(at date: Date?, minutes: Int) async {
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard let date, date > .now,
              (try? await center.requestAuthorization(options: [.alert, .sound])) == true
        else { return }
        let content = UNMutableNotificationContent()
        content.title = "\(minutes) min since feed started"
        content.body = "Baby sleeps flat, on the back."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, date.timeIntervalSinceNow), repeats: false)
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
