import Foundation
import UserNotifications

enum ReminderNotificationService {
    private static let trialReminderID = "proofsnap.trial.day5"

    /// Schedules a 100% offline local reminder on Day 5 of the 7-day annual trial,
    /// fulfilling the exact transparency promise shown on TrialTimelineCard.
    static func scheduleTrialDay5Reminder(annualPrice: String) async {
        let center = UNUserNotificationCenter.current()
        guard await requestAuthorization(center: center) else { return }

        center.removePendingNotificationRequests(withIdentifiers: [trialReminderID])

        let content = UNMutableNotificationContent()
        content.title = L10n.tr("notif.trialDay5Title")
        content.body = L10n.format("notif.trialDay5BodyFormat", annualPrice)
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5 * 86_400, repeats: false)
        let request = UNNotificationRequest(identifier: trialReminderID, content: content, trigger: trigger)
        try? await center.add(request)
    }

    /// Schedules a 100% offline local reminder to re-book a recurring client visit.
    @discardableResult
    static func scheduleNextVisitReminder(job: Job, daysFromNow: Int) async -> Bool {
        let center = UNUserNotificationCenter.current()
        guard await requestAuthorization(center: center) else { return false }

        let identifier = "proofsnap.revisit.\(job.id.uuidString)"
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        let safeDays = max(1, daysFromNow)
        let content = UNMutableNotificationContent()
        content.title = L10n.format("notif.nextVisitTitleFormat", job.clientName)
        content.body = L10n.format("notif.nextVisitBodyFormat", job.clientName)
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(safeDays * 86_400), repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        do {
            try await center.add(request)
            return true
        } catch {
            return false
        }
    }

    private static func requestAuthorization(center: UNUserNotificationCenter) async -> Bool {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        case .denied:
            return false
        @unknown default:
            return false
        }
    }
}
