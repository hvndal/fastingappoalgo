import SwiftUI

/// The first run when `isOnboarding`, otherwise the safety notes.
struct SafetyView: View {
    var isOnboarding = false

    var body: some View {
        if isOnboarding {
            OnboardingView().interactiveDismissDisabled()
        } else {
            SafetyNotesView()
        }
    }
}

/// Free, and reachable from settings at any time.
struct SafetyNotesView: View {
    @EnvironmentObject private var model: EmberModel
    @State private var showsWhenToStop = false

    var body: some View {
        ScreenScaffold(String(localized: "Safety notes")) {
            ScreenWarningCard(title: String(localized: "Get help now if"),
                              text: String(localized: "You feel faint or confused, have chest pain or a racing heart, or feel very weak."))
            ScreenCard(border: Theme.danger, borderWidth: 2) {
                Text("Ask a doctor first if you:")
                    .font(.emberText(20, weight: .semibold, relativeTo: .title3))
                    .foregroundStyle(Theme.danger)
                    .accessibilityAddTraits(.isHeader)
                DoctorFirstList()
                Text(EmberText.doNotFast).font(.emberText(14, weight: .semibold))
            }
            note(String(localized: "Very long fasts"),
                 String(localized: "At 72 hours, or 30 hours without water, we ask you to stop."))
            // No food prompts inside a dry window.
            if model.snapshot(at: .now).allowsDrinkPrompts {
                note(String(localized: "Breaking a 36h+ fast"),
                     String(localized: "Start light: broth or eggs before a heavy meal."))
            }
            Button { showsWhenToStop = true } label: {
                ScreenLinkLabel(title: String(localized: "When to stop"))
            }
            .buttonStyle(.plain)
            ScreenCaption(text: String(localized: "EmberState is not a medical app. Its times are estimates."))
        }
        .sheet(isPresented: $showsWhenToStop) { WhenToStopView() }
    }

    private func note(_ title: String, _ text: String) -> some View {
        ScreenCard {
            Text(title)
                .font(.emberText(20, weight: .semibold, relativeTo: .title3))
                .accessibilityAddTraits(.isHeader)
            Text(text).font(.emberText(16))
        }
    }
}
