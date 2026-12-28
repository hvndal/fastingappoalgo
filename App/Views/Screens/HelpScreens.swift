import ActivityKit
import SwiftUI
import UIKit

/// How the unlocked extras are set up, with the iOS limits said plainly.
struct LiveActivityHelpView: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var enabled = ActivityAuthorizationInfo().areActivitiesEnabled

    var body: some View {
        ScreenScaffold(String(localized: "Live Activity")) {
            if enabled {
                ScreenStep(number: 1, title: String(localized: "It starts with your fast"),
                           detail: String(localized: "It shows on the Lock Screen and in the Dynamic Island."))
                ScreenStep(number: 2, title: String(localized: "Up to 8 hours at a time"),
                           detail: String(localized: "Open the app to start it again. Widgets cover longer fasts."))
                ScreenStep(number: 3, title: String(localized: "Stages do not change by themselves"),
                           detail: String(localized: "It says the next stage was reached until you open the app."))
            } else {
                Text("LIVE ACTIVITIES ARE OFF")
                    .font(.emberDisplay(44))
                    .accessibilityAddTraits(.isHeader)
                Text("Turn them on for EmberState in iOS Settings. Widgets still work.")
                    .font(.emberText(16))
                Button("OPEN SETTINGS") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .buttonStyle(ScreenButtonStyle())
            }
            ScreenCaption()
        }
        .task(id: scenePhase) { enabled = ActivityAuthorizationInfo().areActivitiesEnabled }
    }
}

struct WidgetHelpView: View {
    var body: some View {
        ScreenScaffold(String(localized: "Widgets and StandBy")) {
            ScreenEyebrow(String(localized: "HOME SCREEN"))
            ScreenStep(number: 1, title: String(localized: "Touch and hold the Home Screen"),
                       detail: String(localized: "Tap Edit, then Add Widget."))
            ScreenStep(number: 2, title: String(localized: "Choose EmberState"),
                       detail: String(localized: "Pick a size and add it."))
            ScreenEyebrow(String(localized: "LOCK SCREEN"))
            ScreenStep(number: 3, title: String(localized: "Touch and hold the Lock Screen"),
                       detail: String(localized: "Tap Customize, then add an EmberState widget."))
            ScreenEyebrow(String(localized: "STANDBY"))
            ScreenStep(number: 4, title: String(localized: "Charge your iPhone on its side"),
                       detail: String(localized: "Add the EmberState widget to the StandBy stack."))
            ScreenCaption()
        }
    }
}

struct SiriHelpView: View {
    private var appName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "EmberState"
    }

    var body: some View {
        ScreenScaffold(String(localized: "Siri and Action button")) {
            ScreenEyebrow(String(localized: "SAY TO SIRI"))
            phrase(String(localized: "I'm done eating with \(appName)"), String(localized: "Starts the timer."))
            phrase(String(localized: "I ate with \(appName)"), String(localized: "Stops the timer."))
            phrase(String(localized: "Check \(appName)"), String(localized: "Says the estimated stage."))
            if #available(iOS 18.0, *) {
                ScreenEyebrow(String(localized: "CONTROL CENTER AND ACTION BUTTON"))
                ScreenStep(number: 1, title: String(localized: "Control Center"),
                           detail: String(localized: "Open it, tap the plus, then add the \(appName) control."))
                ScreenStep(number: 2, title: String(localized: "Action button"),
                           detail: String(localized: "In Settings, choose Action Button, then Controls, then \(appName)."))
            }
            Text("A fast of 24 hours or more is never ended by one tap or one phrase. It asks you to confirm.")
                .font(.emberText(14, weight: .semibold))
            ScreenCaption()
        }
    }

    private func phrase(_ words: String, _ effect: String) -> some View {
        ScreenCard {
            Text(verbatim: "“\(words)”").font(.emberText(16, weight: .semibold))
            Text(effect).font(.emberText(14)).foregroundStyle(Theme.muted)
        }
        .accessibilityElement(children: .combine)
    }
}
