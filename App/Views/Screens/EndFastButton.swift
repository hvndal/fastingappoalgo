import SwiftUI

/// "I ate", from a screen other than home. It goes through the same guard as every other route:
/// a fast of 24 hours or more needs the hold, and ending a dry window early asks first.
/// Shows nothing while no fast is running.
struct EndFastButton: View {
    private let onEnded: () -> Void

    @EnvironmentObject private var model: EmberModel
    @State private var needsHold = false
    @State private var confirmingEarly = false

    init(onEnded: @escaping () -> Void = {}) {
        self.onEnded = onEnded
    }

    var body: some View {
        let snapshot = model.snapshot(at: .now)
        if snapshot.isFasting {
            if needsHold || snapshot.requiresEndConfirmation {
                VStack(spacing: 8) {
                    HoldToConfirmButton(title: String(localized: "HOLD TO END · I ATE"),
                                        accessibilityTitle: String(localized: "End fast, I ate")) {
                        model.confirmEndFast()
                        onEnded()
                    }
                    Text("Press and hold. Letting go early cancels.")
                        .font(.emberText(12))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity)
                }
            } else {
                Button("I ATE · END MY FAST") { tapped() }
                    .buttonStyle(ScreenButtonStyle())
                    .confirmationDialog("End this fast early?", isPresented: $confirmingEarly,
                                        titleVisibility: .visible) {
                        Button("I ate") { end() }
                        Button("Keep fasting", role: .cancel) {}
                    } message: {
                        Text("Your fasting window is still open.")
                    }
            }
        }
    }

    private func tapped() {
        let snapshot = model.snapshot(at: .now)
        if snapshot.requiresEndConfirmation {
            // It passed 24 hours while this screen was open.
            needsHold = true
        } else if snapshot.isDry && snapshot.religious?.current != nil {
            confirmingEarly = true
        } else {
            end()
        }
    }

    private func end() {
        // The same tap and blip as home, only when the fast really ends here: past 24 hours
        // `setFasting` only opens the hold.
        let snapshot = model.snapshot(at: .now)
        if snapshot.isFasting && !snapshot.requiresEndConfirmation {
            Haptics.flip(on: false)
            if snapshot.settings.sounds { Chiptune.play([784, 523]) }
        }
        model.setFasting(false)
        onEnded()
    }
}
