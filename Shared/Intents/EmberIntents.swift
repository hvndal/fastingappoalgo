import AppIntents
import SwiftUI

private let lockedDialog = IntentDialog("Siri controls come with the lifetime unlock.")

/// How long ago eating stopped, so Siri can start a fast in the past.
enum StoppedEating: String, AppEnum {
    case justNow, halfHour, oneHour, twoHours, threeHours

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "When you stopped eating"

    static var caseDisplayRepresentations: [StoppedEating: DisplayRepresentation] = [
        .justNow: "just now",
        .halfHour: "half an hour ago",
        .oneHour: "an hour ago",
        .twoHours: "two hours ago",
        .threeHours: "three hours ago",
    ]

    var minutes: Int {
        switch self {
        case .justNow: return 0
        case .halfHour: return 30
        case .oneHour: return 60
        case .twoHours: return 120
        case .threeHours: return 180
        }
    }
}

struct StartFastIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Start Fast"
    static var description = IntentDescription("Start the fasting timer: I'm done eating.")

    @Parameter(title: "Stopped eating")
    var stopped: StoppedEating?

    static var parameterSummary: some ParameterSummary {
        Summary("Start fast, stopped eating \(\.$stopped)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        guard SharedStore.shared.isUnlocked else {
            return .result(dialog: lockedDialog, view: EmberSnippetView.locked)
        }
        guard SharedStore.shared.safetyAcknowledged else {
            return .result(dialog: "Open the app once to read the safety notes first.",
                           view: EmberSnippetView(surface: EmberSurface(.current())))
        }
        let before = EmberSnapshot.current()
        if before.isFasting {
            return .result(dialog: "A fast is already running.",
                           view: EmberSnippetView(surface: EmberSurface(before)))
        }
        let minutes = stopped?.minutes ?? 0
        let start = Date.now.addingTimeInterval(-Double(minutes) * 60)
        if case .needsConfirmation(let hours) = await FastController.start(at: start) {
            // Throws, changing nothing, unless the user confirms.
            try await requestConfirmation(result: .result(
                dialog: "You are \(Int(hours)) hours into a fast. Move its start?"))
            await FastController.startAfterConfirmation(at: start)
        }
        var dialog: IntentDialog = "Okay. I'm counting from now."
        if minutes > 0 { dialog = "Done. Counting from \(EmberSurface.clock(start))." }
        return .result(dialog: dialog, view: EmberSnippetView(surface: EmberSurface(.current())))
    }
}

struct EndFastIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "End Fast"
    static var description = IntentDescription("Stop the fasting timer: I ate.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        guard SharedStore.shared.isUnlocked else {
            return .result(dialog: lockedDialog, view: EmberSnippetView.locked)
        }
        let snapshot = EmberSnapshot.current()
        guard snapshot.isFasting else {
            return .result(dialog: "No fast is running.",
                           view: EmberSnippetView(surface: EmberSurface(snapshot)))
        }
        if case .needsConfirmation(let hours) = await FastController.end() {
            // Throws, leaving the fast running, unless the user confirms.
            let body = EmberText.endLongBody(hours: Int(hours), isDry: snapshot.isDry)
            try await requestConfirmation(result: .result(dialog: "\(EmberText.endLongTitle) \(body)"))
            await FastController.endAfterConfirmation()
        }
        let after = EmberSnapshot.current()
        // No food suggestions while a dry window is still open.
        if ReminderPlan.needsRefeedNote(elapsedHours: snapshot.guardElapsedHours) && after.allowsDrinkPrompts {
            let view = EmberSnippetView(
                art: SpriteData.brothBowl[0], greenScreen: snapshot.settings.greenScreen,
                eyebrow: String(localized: "START LIGHT"), value: snapshot.elapsedText,
                line: String(localized: "Timer stopped. Take it slowly."),
                footnotes: [String(localized: "Stop and get help if faint, confused, chest pain or severe weakness.")])
            return .result(dialog: "Noted. Start light — broth or eggs before a heavy meal.", view: view)
        }
        let view = EmberSnippetView(
            art: SpriteData.idle[0], greenScreen: snapshot.settings.greenScreen,
            eyebrow: String(localized: "NOT FASTING"), value: String(localized: "Eating"),
            line: String(localized: "Say \"I'm done eating\" when you stop."), tint: .muted,
            footnotes: [String(localized: "Nothing is saved as history.")])
        return .result(dialog: "Noted. Timer stopped at \(snapshot.elapsedText).", view: view)
    }
}

/// Backs the Control Center switch, the Action button and the buttons on widgets and the Live
/// Activity. None of them can ask, so a fast of 24 hours or more keeps running.
struct ToggleFastIntent: SetValueIntent, LiveActivityIntent {
    static var title: LocalizedStringResource = "Fasting Switch"

    @Parameter(title: "Fasting")
    var value: Bool

    init() {}

    init(value: Bool) {
        self.value = value
    }

    func perform() async throws -> some IntentResult {
        guard SharedStore.shared.isUnlocked else { return .result() }
        if value != EmberSnapshot.current().isFasting {
            if value {
                if SharedStore.shared.safetyAcknowledged { await FastController.start() }
            } else if case .needsConfirmation = await FastController.end() {
                await NotificationScheduler.sendHoldToEndNote()
            }
        }
        return .result()
    }
}

struct CheckModeIntent: AppIntent {
    static var title: LocalizedStringResource = "Check Mode"
    static var description = IntentDescription("Hear the estimated phase of the current fast.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        guard SharedStore.shared.isUnlocked else {
            return .result(dialog: lockedDialog, view: EmberSnippetView.locked)
        }
        let snapshot = EmberSnapshot.current()
        let surface = EmberSurface(snapshot)
        let dialog: IntentDialog
        if let warning = snapshot.warning {
            dialog = "\(snapshot.elapsedText) in. \(warning)"
        } else if !snapshot.isFasting {
            dialog = "You're not fasting right now."
        } else {
            let said: String
            if snapshot.isDry {
                said = String(localized: "\(snapshot.elapsedText) into your dry fast.")
            } else if let phase = snapshot.phase, !snapshot.preset.isInfoOnly {
                said = String(localized: "\(snapshot.elapsedText) in — \(phase.spoken).")
            } else {
                said = String(localized: "\(snapshot.elapsedText) since your last meal.")
            }
            if EndGuard.requiresConfirmation(elapsedHours: snapshot.elapsedHours) {
                dialog = "\(said) \(EmberText.longFastWarning)"
            } else {
                dialog = "\(said)"
            }
        }
        return .result(dialog: dialog, view: EmberSnippetView(surface: surface))
    }
}

/// "How long until iftar?" and "When does my fast end?". It counts down to a window's end or
/// to a style's target under 24 hours, and never toward 24 hours or beyond.
struct TimeUntilFastEndsIntent: AppIntent {
    static var title: LocalizedStringResource = "Time Until Fast Ends"
    static var description = IntentDescription("Hear how long until iftar, nightfall or the end of your window.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        guard SharedStore.shared.isUnlocked else {
            return .result(dialog: lockedDialog, view: EmberSnippetView.locked)
        }
        let answer = Self.answer(for: .current())
        return .result(dialog: answer.dialog, view: answer.view)
    }

    @MainActor
    private static func answer(for snapshot: EmberSnapshot) -> (dialog: IntentDialog, view: EmberSnippetView) {
        let surface = EmberSurface(snapshot)
        let plain = EmberSnippetView(surface: surface)
        let mode = surface.mode
        let zone = EmberSurface.timeZone(for: snapshot)

        /// Spoken religious times always carry the confirm and exemption lines.
        func religious(_ text: String) -> IntentDialog {
            IntentDialog(full: "\(text) \(EmberSurface.confirmLine(mode)) \(EmberText.exemptions)",
                         supporting: "\(text)")
        }

        if let warning = snapshot.warning {
            return ("\(snapshot.elapsedText) in. \(warning)", plain)
        }
        if mode != nil && snapshot.religious == nil {
            // Two plain returns, so that Xcode puts both sentences in the string catalog.
            if snapshot.religiousSettings.place == nil {
                return ("Open EmberState and pick your city to get the times.", plain)
            }
            return ("Sun times could not be worked out for your city.", plain)
        }
        // Counting down, and the answer when the user ate before the window ended.
        if let window = snapshot.religious?.current {
            let left = EmberSurface.remaining(window.end, from: snapshot.now)
            let spoken = EmberSurface.spoken(left)
            let end = EmberSurface.clock(window.end, in: zone)
            let text: String
            switch mode {
            case .ramadan?:
                text = snapshot.isFasting
                    ? String(localized: "\(spoken) until iftar.")
                    : String(localized: "You marked that you ate. Iftar is at \(end).")
            case .jewish?:
                text = snapshot.isFasting
                    ? String(localized: "About \(spoken), at nightfall.")
                    : String(localized: "You marked that you ate. Nightfall is at \(end).")
            case .custom?, nil:
                text = snapshot.isFasting
                    ? String(localized: "\(spoken) until your window ends, at \(end).")
                    : String(localized: "You marked that you ate. Your window ends at \(end).")
            }
            return (religious(text), plain)
        }
        guard snapshot.isFasting else {
            guard let next = snapshot.religious?.next else {
                return ("You're not fasting right now.", plain)
            }
            var style = Date.FormatStyle.dateTime.weekday(.wide).hour().minute()
            // A weekday alone would read as this week.
            if next.start.timeIntervalSince(snapshot.now) > 6 * 86400 { style = style.month(.wide).day() }
            style.timeZone = zone
            let text = String(localized: "You're not fasting right now. The next fast begins \(next.start.formatted(style)).")
            return (religious(text), EmberSnippetView(surface: surface,
                                                      footnotes: [EmberSurface.confirmLine(mode), EmberText.exemptions]))
        }
        if surface.state == .windowOver {
            return (religious(String(localized: "Your fast window has ended. You can eat now.")), plain)
        }
        if EndGuard.requiresConfirmation(elapsedHours: snapshot.elapsedHours) {
            return ("\(snapshot.elapsedText) since your last meal. \(EmberText.longFastWarning)", plain)
        }
        guard let target = snapshot.targetHours, !snapshot.preset.isInfoOnly else {
            return ("\(snapshot.elapsedText) since your last meal. No end time is set, so eat when you're ready.", plain)
        }
        guard !EndGuard.requiresConfirmation(elapsedHours: Double(target)), let start = snapshot.start else {
            return ("\(snapshot.elapsedText) since your last meal. There is no countdown for fasts of 24 hours or more.",
                    plain)
        }
        let name = snapshot.preset.id == Presets.customID ? String(localized: "\(target)h") : snapshot.preset.name
        let end = start.addingTimeInterval(Double(target) * 3600)
        guard end > snapshot.now else {
            return ("Your \(name) window is complete. Eat when you're ready.", plain)
        }
        let left = EmberSurface.remaining(end, from: snapshot.now)
        let stage = snapshot.isDry ? "" : snapshot.phase.map { " · \(EmberSurface.sentenceCase($0.title))" } ?? ""
        let view = EmberSnippetView(
            art: surface.art, greenScreen: surface.green, eyebrow: name, value: EmberSurface.short(left),
            line: String(localized: "\(snapshot.elapsedText) in") + stage,
            meter: min(1, snapshot.elapsedHours / Double(target)), tint: surface.tint,
            footnotes: [EmberText.caption])
        return ("\(EmberSurface.spoken(left)) left in your \(name) window.", view)
    }
}
