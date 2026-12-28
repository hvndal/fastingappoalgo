import Foundation

/// Everything a view needs to draw one moment.
struct EmberSnapshot {
    /// When the running fast began: the open window's start in a religious or custom mode,
    /// otherwise the timer the user started. Nil while eating.
    let start: Date?
    /// The timer the user started, if any.
    let manualStart: Date?
    let now: Date
    let heavyCarbs: Bool
    let preset: Preset
    let targetHours: Int?
    let settings: EmberSettings
    /// Set in a religious or custom window mode once its times can be worked out.
    let religious: ReligiousStatus?
    let religiousSettings: ReligiousSettings

    static func current(at now: Date = .now, store: SharedStore = .shared) -> EmberSnapshot {
        make(at: now, manualStart: store.startTime, heavyCarbs: store.lastMealHeavyCarbs,
             mode: store.selectedMode, settings: store.settings, religious: store.religious,
             religiousSince: store.religiousSince, religiousEndedAt: store.religiousEndedAt)
    }

    static func make(at now: Date, manualStart: Date?, heavyCarbs: Bool, mode: String,
                     settings: EmberSettings, religious: ReligiousSettings,
                     religiousSince: Date?, religiousEndedAt: Date?) -> EmberSnapshot {
        var preset = Presets.preset(id: mode)
        let religiousMode = ReligiousMode(presetID: mode)
        if religiousMode == .custom { preset = preset.dry(religious.custom.isDry) }
        let status = religiousMode.flatMap {
            ReligiousSchedule.status($0, settings: religious, now: now,
                                     since: religiousSince, endedAt: religiousEndedAt)
        }
        return EmberSnapshot(start: status?.open?.start ?? manualStart, manualStart: manualStart, now: now,
                             heavyCarbs: heavyCarbs, preset: preset,
                             targetHours: Presets.targetHours(id: mode, customHours: settings.customHours),
                             settings: settings, religious: status, religiousSettings: religious)
    }

    var isFasting: Bool { start != nil }
    var elapsedHours: Double { start.map { PhaseEngine.elapsedHours(start: $0, now: now) } ?? 0 }
    var phase: FastingPhase? { start.map { PhaseEngine.phase(start: $0, now: now, heavyCarbs: heavyCarbs) } }

    /// A dry fast shows no stage name and no drink, water or salt prompt.
    var isDry: Bool { preset.isDry }
    var isDryFasting: Bool { isDry && isFasting }

    /// False during a dry fast and for the whole of a dry window, even after an early "I ate".
    var allowsDrinkPrompts: Bool { !(isDry && (isFasting || religious?.current != nil)) }

    /// The longest of the fasts that "I ate" would end, for the 24 hour rule.
    var guardElapsedHours: Double {
        [manualStart, religious?.open?.start].compactMap { $0 }
            .map { PhaseEngine.elapsedHours(start: $0, now: now) }.max() ?? 0
    }

    /// True when ending needs a hold or an explicit confirmation.
    var requiresEndConfirmation: Bool {
        isFasting && EndGuard.requiresConfirmation(elapsedHours: guardElapsedHours)
    }

    var title: String { isDryFasting ? EmberText.dryTitle : phase?.title ?? EmberText.idleTitle }
    var subtitle: String { isDryFasting ? EmberText.drySubtitle : phase?.subtitle ?? EmberText.idleSubtitle }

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
        if isDry {
            return elapsedHours >= ReminderPlan.dryStopHour ? EmberText.dryStop : nil
        }
        if elapsedHours >= ReminderPlan.stopHour {
            return String(localized: "Past 72 hours. Please eat and contact a doctor.")
        }
        return nil
    }
}
