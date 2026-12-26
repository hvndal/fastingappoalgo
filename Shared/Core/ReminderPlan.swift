import Foundation

public enum ReminderKind: Equatable, Sendable {
    case phase(FastingPhase)
    case electrolytes
    case refeed
    case stop
}

public struct Reminder: Equatable, Sendable {
    public let id: String
    public let kind: ReminderKind
    public let hour: Double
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

    /// Every notification for a fast, in time order. Delivery times are `start + hour`.
    public static func reminders(_ options: ReminderOptions) -> [Reminder] {
        var result: [Reminder] = []
        if options.phaseAlerts {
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
        result.append(Reminder(id: "ember.refeed", kind: .refeed, hour: refeedHour))
        result.append(Reminder(id: "ember.stop", kind: .stop,
                               hour: options.isDryFast ? dryStopHour : stopHour))
        return result.sorted { $0.hour < $1.hour }
    }

    public static func needsRefeedNote(elapsedHours: Double) -> Bool { elapsedHours >= refeedHour }
}
