import Foundation

/// Estimated metabolic window. Time-based only, never a measurement.
public enum FastingPhase: Int, CaseIterable, Codable, Comparable, Sendable {
    case fed, settling, fatBurn, ketosis, deep

    public static func < (lhs: FastingPhase, rhs: FastingPhase) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Pure state machine: the same inputs always give the same phase.
public enum PhaseEngine {
    public static let heavyCarbOffsetHours = 3.0

    /// Hour at which a phase begins. A carb-heavy last meal pushes fat burn and later back by 3h.
    public static func startHour(of phase: FastingPhase, heavyCarbs: Bool) -> Double {
        let offset = heavyCarbs ? heavyCarbOffsetHours : 0
        switch phase {
        case .fed: return 0
        case .settling: return 5
        case .fatBurn: return 12 + offset
        case .ketosis: return 18 + offset
        case .deep: return 24 + offset
        }
    }

    public static func phase(elapsedHours: Double, heavyCarbs: Bool) -> FastingPhase {
        FastingPhase.allCases.last { elapsedHours >= startHour(of: $0, heavyCarbs: heavyCarbs) } ?? .fed
    }

    public static func phase(start: Date, now: Date, heavyCarbs: Bool) -> FastingPhase {
        phase(elapsedHours: elapsedHours(start: start, now: now), heavyCarbs: heavyCarbs)
    }

    public static func elapsedHours(start: Date, now: Date) -> Double {
        max(0, now.timeIntervalSince(start)) / 3600
    }

    public static func date(of phase: FastingPhase, start: Date, heavyCarbs: Bool) -> Date {
        start.addingTimeInterval(startHour(of: phase, heavyCarbs: heavyCarbs) * 3600)
    }

    /// The next phase change strictly after `now`, if any.
    public static func nextChange(start: Date, now: Date, heavyCarbs: Bool) -> (phase: FastingPhase, date: Date)? {
        for phase in FastingPhase.allCases {
            let date = date(of: phase, start: start, heavyCarbs: heavyCarbs)
            if date > now { return (phase, date) }
        }
        return nil
    }
}
