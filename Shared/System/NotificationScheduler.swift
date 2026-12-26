import Foundation
import UserNotifications

enum NotificationScheduler {
    private static let prefix = "ember."

    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Replaces every pending Ember notification with the plan for this fast.
    static func reschedule(for snapshot: EmberSnapshot, unlocked: Bool) async {
        await cancelAll()
        guard let start = snapshot.start, !snapshot.preset.isInfoOnly else { return }
        let settings = snapshot.settings
        let options = ReminderOptions(
            phaseAlerts: settings.phaseAlerts,
            electrolytes: settings.electrolytes,
            electrolyteHours: unlocked ? settings.electrolyteHours : ReminderOptions.defaultElectrolyteHours,
            heavyCarbs: snapshot.heavyCarbs,
            isDryFast: snapshot.preset.isDry)

        let center = UNUserNotificationCenter.current()
        for reminder in ReminderPlan.reminders(options) {
            let delay = start.addingTimeInterval(reminder.hour * 3600).timeIntervalSinceNow
            guard delay > 1 else { continue }
            let request = UNNotificationRequest(
                identifier: reminder.id,
                content: content(for: reminder.kind),
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false))
            try? await center.add(request)
        }
    }

    static func cancelAll() async {
        let center = UNUserNotificationCenter.current()
        let ids = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    static func sendRefeedNote() async {
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(
            identifier: "ember.refeed.end", content: content(for: .refeed),
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)))
    }

    private static func content(for kind: ReminderKind) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        switch kind {
        case .phase(let phase):
            content.title = phase.title
            content.body = phase.subtitle
            content.interruptionLevel = .passive
        case .electrolytes:
            content.title = String(localized: "Electrolytes")
            content.body = String(localized: "Pinch of salt & water if you feel flat. Skip extra salt with blood pressure, kidney or heart trouble.")
            content.sound = .default
        case .refeed:
            content.title = String(localized: "Gentle refeed")
            content.body = String(localized: "Start light — broth or eggs before a heavy meal.")
            content.sound = .default
        case .stop:
            content.title = String(localized: "Time to check in")
            content.body = String(localized: "This is a very long fast. Consider eating now, and call a doctor if you feel unwell.")
            content.sound = .default
        }
        return content
    }
}
