import AppIntents
import SwiftUI

private let lockedDialog = IntentDialog("Unlock Lifetime in the app to use this.")

struct StartFastIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Start Fast"
    static var description = IntentDescription("Start the fasting timer now.")

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard SharedStore.shared.isUnlocked else { return .result(dialog: lockedDialog) }
        guard SharedStore.shared.safetyAcknowledged else {
            return .result(dialog: "Open the app once to read the safety notes first.")
        }
        if SharedStore.shared.startTime != nil { return .result(dialog: "A fast is already running.") }
        await FastController.start()
        return .result(dialog: "Fast started.")
    }
}

struct EndFastIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "End Fast"
    static var description = IntentDescription("Stop the fasting timer.")

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard SharedStore.shared.isUnlocked else { return .result(dialog: lockedDialog) }
        let snapshot = EmberSnapshot.current()
        guard snapshot.isFasting else { return .result(dialog: "No fast is running.") }
        await FastController.end()
        if ReminderPlan.needsRefeedNote(elapsedHours: snapshot.elapsedHours) {
            return .result(dialog: "Fast ended. Start light — broth or eggs before a heavy meal.")
        }
        return .result(dialog: "Fast ended. Enjoy your meal.")
    }
}

/// Backs the Control Center switch and the Action button.
struct ToggleFastIntent: SetValueIntent, LiveActivityIntent {
    static var title: LocalizedStringResource = "Fasting Switch"

    @Parameter(title: "Fasting")
    var value: Bool

    func perform() async throws -> some IntentResult {
        guard SharedStore.shared.isUnlocked, SharedStore.shared.safetyAcknowledged else { return .result() }
        if value != (SharedStore.shared.startTime != nil) {
            if value { await FastController.start() } else { await FastController.end() }
        }
        return .result()
    }
}

struct CheckModeIntent: AppIntent {
    static var title: LocalizedStringResource = "Check Mode"
    static var description = IntentDescription("Hear the estimated phase of the current fast.")

    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let snapshot = EmberSnapshot.current()
        let dialog: IntentDialog
        if !SharedStore.shared.isUnlocked {
            dialog = lockedDialog
        } else if let phase = snapshot.phase {
            dialog = IntentDialog("\(snapshot.elapsedText) in — \(phase.spoken).")
        } else {
            dialog = IntentDialog("You're not fasting right now.")
        }
        return .result(dialog: dialog, view: ModeSnippetView(snapshot: snapshot, locked: !SharedStore.shared.isUnlocked))
    }
}

struct ModeSnippetView: View {
    let snapshot: EmberSnapshot
    let locked: Bool

    var body: some View {
        HStack(spacing: 16) {
            PixelSpriteView(kind: SpriteKind(locked ? nil : snapshot.phase), greenScreen: snapshot.settings.greenScreen)
                .frame(width: 72, height: 72)
                .padding(8)
                .background(Theme.screen(green: snapshot.settings.greenScreen), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(locked ? String(localized: "LOCKED") : snapshot.title).font(.pixelLabel(.headline))
                if !locked && snapshot.isFasting {
                    Text(snapshot.elapsedText).font(.title2.monospacedDigit())
                }
                Text("Estimate only, not medical advice.").font(.caption2).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding()
    }
}
