import Foundation
import UserNotifications

enum NotificationScheduler {
    private static let prefix = "ember."
    /// Notes sent in answer to a tap. A refresh that follows must not take them back.
    private static let notes: Set<String> = ["ember.refeed.end", "ember.longend"]

    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Replaces every pending Ember notification with the plan for this fast and, in a
    /// religious or custom mode, for the coming windows.
    static func reschedule(for snapshot: EmberSnapshot, unlocked: Bool) async {
        await cancelAll()
        guard !snapshot.preset.isInfoOnly else { return }
        let settings = snapshot.settings
        let religious = snapshot.religiousSettings
        let mode = ReligiousMode(presetID: snapshot.preset.id)
        let windows = mode.map {
            ReligiousSchedule.windows($0, settings: religious, endingAfter: snapshot.now,
                                      limit: ReminderPlan.windowsAhead)
        } ?? []
        let options = ReminderOptions(
            phaseAlerts: settings.phaseAlerts,
            electrolytes: settings.electrolytes,
            electrolyteHours: unlocked ? settings.electrolyteHours : ReminderOptions.defaultElectrolyteHours,
            heavyCarbs: snapshot.heavyCarbs,
            isDryFast: snapshot.isDry)
        let plan = ReminderPlan.schedule(
            fastStart: snapshot.start, openWindow: snapshot.religious?.open, windows: windows, options: options,
            startLeadMinutes: religious.startReminder ? mode?.startLeadMinutes : nil,
            remindAtEnd: religious.endReminder, now: snapshot.now)

        // A custom window with clock times and water allowed is no religious time.
        let computed = mode != .custom || snapshot.isDry
            || religious.custom.start.needsPlace || religious.custom.end.needsPlace
        let center = UNUserNotificationCenter.current()
        for reminder in plan {
            let delay = reminder.date.timeIntervalSinceNow
            guard delay > 1 else { continue }
            let request = UNNotificationRequest(
                identifier: reminder.id,
                content: content(for: reminder, isDry: snapshot.isDry, mode: mode,
                                 timeZone: religious.place?.timeZone ?? .current, computed: computed),
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false))
            try? await center.add(request)
        }
    }

    static func cancelAll() async {
        let center = UNUserNotificationCenter.current()
        let ids = await center.pendingNotificationRequests().map(\.identifier)
            .filter { $0.hasPrefix(prefix) && !notes.contains($0) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    static func sendRefeedNote() async {
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(
            identifier: "ember.refeed.end", content: content(for: .refeed),
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)))
    }

    /// For a control or Action button, which cannot ask for confirmation itself.
    static func sendHoldToEndNote() async {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Fast still running")
        content.body = String(localized: "This fast is over 24 hours. Open the app and hold to end it.")
        content.sound = .default
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(
            identifier: "ember.longend", content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)))
    }

    private static func content(for reminder: ScheduledReminder, isDry: Bool, mode: ReligiousMode?,
                                timeZone: TimeZone, computed: Bool) -> UNMutableNotificationContent {
        guard let window = reminder.window else { return content(for: reminder.kind, isDry: isDry) }
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = timeZone
        let note = UNMutableNotificationContent()
        note.sound = .default
        let starting = reminder.kind == .windowStarting
        switch mode {
        case .ramadan?:
            note.title = starting ? String(localized: "Suhoor ends soon") : String(localized: "Iftar")
            note.body = starting
                ? String(localized: "Dawn is at \(window.start.formatted(style)). Confirm with your mosque.")
                : String(localized: "The sun has set. You can eat now. Tap I ATE when you break your fast. Confirm times with your mosque.")
        case .jewish?:
            note.title = starting ? String(localized: "The fast begins soon") : String(localized: "Nightfall")
            note.body = starting
                ? String(localized: "Begins at \(window.start.formatted(style)). Confirm with your rabbi or community. Many traditions exempt people who are ill, pregnant or nursing.")
                : String(localized: "The fast has ended. Tap I ATE when you eat. Confirm times with your rabbi or community.")
        case .custom?, nil:
            note.title = starting ? String(localized: "Your window starts soon")
                : String(localized: "Your window has ended")
            note.body = starting
                ? String(localized: "Starts at \(window.start.formatted(style)).")
                : String(localized: "You can eat now. Tap I ATE when you do.")
            if computed { note.body += " \(EmberText.confirmTimes)" }
        }
        // Every computed religious time carries the exemptions. The Jewish start says it above.
        var saidAbove = false
        if case .jewish? = mode { saidAbove = starting }
        if computed && !saidAbove {
            note.body += " \(EmberText.exemptions)"
        }
        return note
    }

    private static func content(for kind: ReminderKind, isDry: Bool = false) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        switch kind {
        case .phase(let phase):
            content.title = phase.title
            content.body = String(localized: "\(phase.subtitle). Estimate only.")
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
            content.body = isDry ? EmberText.dryStop
                : String(localized: "This is a very long fast. Consider eating now, and call a doctor if you feel unwell.")
            content.sound = .default
        case .windowStarting, .windowEnding:
            // These always carry their window and are written above.
            break
        }
        return content
    }
}
