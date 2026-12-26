import Foundation

/// Everything a view needs to draw one moment.
struct EmberSnapshot {
    let start: Date?
    let now: Date
    let heavyCarbs: Bool
    let preset: Preset
    let targetHours: Int?
    let settings: EmberSettings

    static func current(at now: Date = .now, store: SharedStore = .shared) -> EmberSnapshot {
        let mode = store.selectedMode
        let settings = store.settings
        return EmberSnapshot(start: store.startTime, now: now, heavyCarbs: store.lastMealHeavyCarbs,
                             preset: Presets.preset(id: mode),
                             targetHours: Presets.targetHours(id: mode, customHours: settings.customHours),
                             settings: settings)
    }

    var isFasting: Bool { start != nil }
    var elapsedHours: Double { start.map { PhaseEngine.elapsedHours(start: $0, now: now) } ?? 0 }
    var phase: FastingPhase? { start.map { PhaseEngine.phase(start: $0, now: now, heavyCarbs: heavyCarbs) } }
    var title: String { phase?.title ?? EmberText.idleTitle }
    var subtitle: String { phase?.subtitle ?? EmberText.idleSubtitle }

    var progress: Double? {
        guard isFasting, let targetHours else { return nil }
        return min(1, elapsedHours / Double(targetHours))
    }

    /// "19h 12m"
    var elapsedText: String {
        let minutes = Int(elapsedHours * 60)
        return String(localized: "\(minutes / 60)h \(minutes % 60)m")
    }

    var warning: String? {
        guard isFasting else { return nil }
        if preset.isDry && elapsedHours >= ReminderPlan.dryStopHour {
            return String(localized: "Long dry fast. Drink water and get medical advice.")
        }
        if elapsedHours >= ReminderPlan.stopHour {
            return String(localized: "Past 72 hours. Please eat and contact a doctor.")
        }
        return nil
    }
}
