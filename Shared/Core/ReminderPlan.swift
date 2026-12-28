import Foundation

public enum ReminderKind: Equatable, Sendable {
    case phase(FastingPhase)
    case electrolytes
    case refeed
    case stop
    /// A religious or custom window is about to start.
    case windowStarting
    /// Iftar, nightfall or the end of a custom window.
    case windowEnding
}

public struct Reminder: Equatable, Sendable {
    public let id: String
    public let kind: ReminderKind
    public let hour: Double
}

/// A reminder with its delivery time.
public struct ScheduledReminder: Equatable, Sendable {
    public let id: String
    public let kind: ReminderKind
    public let date: Date
    /// The window a `windowStarting` or `windowEnding` reminder is about.
    public let window: FastWindow?
}

public struct ReminderOptions: Equatable, Sendable {
    public var phaseAlerts: Bool
    public var electrolytes: Bool
    public var electrolyteHours: [Int]
    public var heavyCarbs: Bool
    public var isDryFast: Bool

    public static let defaultElectrolyteHours = [18, 24, 36, 48]
    public static let selectableElectrolyteHours = [14, 16, 18, 20, 24, 30, 36, 42, 48, 60]

    public init(phaseAlerts: Bool = true, electrolytes: Bool = true,
                electrolyteHours: [Int] = defaultElectrolyteHours,
                heavyCarbs: Bool = false, isDryFast: Bool = false) {
        self.phaseAlerts = phaseAlerts
        self.electrolytes = electrolytes
        self.electrolyteHours = electrolyteHours
        self.heavyCarbs = heavyCarbs
        self.isDryFast = isDryFast
    }
}

public enum ReminderPlan {
    public static let refeedHour = 36.0
    public static let stopHour = 72.0
    /// Dry fasts get a stop warning well before a water fast would.
    public static let dryStopHour = 30.0

    /// Windows looked ahead, so Ramadan reminders keep arriving while the app stays closed.
    /// iOS keeps at most 64 pending notifications.
    public static let windowsAhead = 14

    /// Every notification for a fast, in time order. Delivery times are `start + hour`.
    public static func reminders(_ options: ReminderOptions) -> [Reminder] {
        var result: [Reminder] = []
        // A dry fast gets no stage names, drink or food prompts: only the warning to stop.
        if options.phaseAlerts && !options.isDryFast {
            for phase in [FastingPhase.fatBurn, .ketosis, .deep] {
                let hour = PhaseEngine.startHour(of: phase, heavyCarbs: options.heavyCarbs)
                result.append(Reminder(id: "ember.phase.\(phase.rawValue)", kind: .phase(phase), hour: hour))
            }
        }
        if options.electrolytes && !options.isDryFast {
            for hour in Set(options.electrolyteHours).sorted() {
                result.append(Reminder(id: "ember.salt.\(hour)", kind: .electrolytes, hour: Double(hour)))
            }
        }
        if !options.isDryFast {
            result.append(Reminder(id: "ember.refeed", kind: .refeed, hour: refeedHour))
        }
        result.append(Reminder(id: "ember.stop", kind: .stop,
                               hour: options.isDryFast ? dryStopHour : stopHour))
        return result.sorted { $0.hour < $1.hour }
    }

    /// Everything still to be delivered after `now`, in time order.
    ///
    /// - `fastStart`: when the running fast began, or nil when none is running.
    /// - `openWindow`: the window the running fast belongs to, if it is a window fast.
    /// - `windows`: current and upcoming windows of a religious or custom mode, earliest first.
    /// - `startLeadMinutes`: how long before a window to say so, or nil for no such reminder.
    public static func schedule(fastStart: Date?, openWindow: FastWindow?, windows: [FastWindow],
                                options: ReminderOptions, startLeadMinutes: Int?, remindAtEnd: Bool,
                                now: Date) -> [ScheduledReminder] {
        var result: [ScheduledReminder] = []

        // A dry stop warning is wrong once a later window has begun (the user ate in between)
        // or once the window's fast has stopped being counted.
        func dryStop(for window: FastWindow) -> Date? {
            let date = window.start.addingTimeInterval(dryStopHour * 3600)
            let replaced = windows.contains { $0.start > window.start && $0.start <= date }
            let counted = date < window.end.addingTimeInterval(ReligiousSchedule.carryHours * 3600)
            return !replaced && counted ? date : nil
        }

        if let fastStart {
            for reminder in reminders(options) {
                var date = fastStart.addingTimeInterval(reminder.hour * 3600)
                if let openWindow {
                    if options.isDryFast {
                        guard let stop = dryStop(for: openWindow) else { continue }
                        date = stop
                    } else if date > openWindow.end {
                        continue
                    }
                } else if options.isDryFast
                            && windows.contains(where: { $0.start > fastStart && $0.start <= date }) {
                    // The window's own start takes over from a timer set the night before.
                    continue
                }
                result.append(ScheduledReminder(id: reminder.id, kind: reminder.kind, date: date, window: nil))
            }
        }

        for window in windows.prefix(windowsAhead) {
            let stamp = Int(window.start.timeIntervalSince1970)
            if let lead = startLeadMinutes {
                result.append(ScheduledReminder(
                    id: "ember.window.start.\(stamp)", kind: .windowStarting,
                    date: window.start.addingTimeInterval(-Double(lead) * 60), window: window))
            }
            if remindAtEnd {
                result.append(ScheduledReminder(id: "ember.window.end.\(stamp)", kind: .windowEnding,
                                                date: window.end, window: window))
            }
            // A window that starts later is warned about even if the app is not opened again.
            if options.isDryFast && window.start > now, let stop = dryStop(for: window) {
                result.append(ScheduledReminder(id: "ember.stop.\(stamp)", kind: .stop, date: stop, window: nil))
            }
        }
        return result.filter { $0.date > now }.sorted { $0.date < $1.date }
    }

    public static func needsRefeedNote(elapsedHours: Double) -> Bool { elapsedHours >= refeedHour }
}
