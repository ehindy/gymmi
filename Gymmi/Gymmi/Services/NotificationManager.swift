import Foundation
#if canImport(UserNotifications)
import UserNotifications
#endif

/// Local notifications only (no push server): rest-timer end alert and
/// a daily workout reminder. The original also had server push for
/// social/streak events, which needs a backend Gymmi does not have.
@MainActor
final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    private let restId = "gymmi.restTimerEnd"
    private let reminderId = "gymmi.workoutReminder"

    func requestAuthorization() {
        #if canImport(UserNotifications)
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        #endif
    }

    /// Alert when the rest timer ends, even if the app is backgrounded.
    func scheduleRestEnd(after seconds: Int, hebrew: Bool) {
        #if canImport(UserNotifications)
        guard seconds > 0 else { return }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [restId])
        let content = UNMutableNotificationContent()
        content.title = hebrew ? "המנוחה הסתיימה" : "Rest over"
        content.body = hebrew ? "קדימה, הסט הבא מחכה." : "Get ready for your next set."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(seconds), repeats: false)
        center.add(UNNotificationRequest(identifier: restId, content: content, trigger: trigger))
        #endif
    }

    func cancelRestEnd() {
        #if canImport(UserNotifications)
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [restId])
        #endif
    }

    /// Daily workout reminder at a fixed local time.
    func scheduleWorkoutReminder(enabled: Bool, hour: Int, minute: Int, hebrew: Bool) {
        #if canImport(UserNotifications)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [reminderId])
        guard enabled else { return }
        requestAuthorization()
        let content = UNMutableNotificationContent()
        content.title = "Gymmi"
        content.body = hebrew ? "זמן לאימון 💪" : "Time for your workout 💪"
        content.sound = .default
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        center.add(UNNotificationRequest(identifier: reminderId, content: content, trigger: trigger))
        #endif
    }
}
