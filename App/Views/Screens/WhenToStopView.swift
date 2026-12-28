import SwiftUI

/// Reachable at every hour, in every mode. Works pushed or presented as a sheet. It names no
/// food or drink, so it is safe inside a dry fast.
struct WhenToStopView: View {
    private let onEnded: (() -> Void)?

    @EnvironmentObject private var model: EmberModel
    @Environment(\.dismiss) private var dismiss

    /// `onEnded` is called after "I ate". Without it the screen goes back one step.
    init(onEnded: (() -> Void)? = nil) {
        self.onEnded = onEnded
    }

    var body: some View {
        let snapshot = model.snapshot(at: .now)
        ScreenScaffold(String(localized: "When to stop")) {
            if let warning = snapshot.warning {
                ScreenWarningCard(title: String(localized: "Stop now"), text: warning)
            }
            ScreenWarningCard(
                title: String(localized: "END YOUR FAST, GET MEDICAL HELP"),
                text: String(localized: "At any hour, if you feel faint, confused or very unwell, end your fast and get medical help. Do the same if you stay dizzy."),
                eyebrow: true)
            ScreenWarningCard(
                title: String(localized: "EMERGENCY"),
                text: String(localized: "For fainting, confusion, a racing or irregular heartbeat, or severe weakness, stop fasting and get emergency help."),
                eyebrow: true)
            ScreenWarningCard(
                title: String(localized: "URGENT"),
                text: String(localized: "Nausea, vomiting, stomach pain, unusual tiredness or trouble breathing need urgent medical help."),
                eyebrow: true)
            Text("Do not use a fasting timer without medical advice if you are pregnant or breastfeeding, have or had an eating disorder, have diabetes, have heart, kidney or liver disease, take regular medicines (especially for blood sugar, blood pressure or heart, water pills, SGLT2 medicines, or any taken with food), are at high risk of bone loss or falls, are underweight, under 18, or older and frail.")
                .font(.emberText(14))
            Text(EmberText.doNotFast)
                .font(.emberText(14, weight: .semibold))
            Text("People on insulin or some other diabetes medicines can have low blood sugar early in a fast.")
                .font(.emberText(14))
            EndFastButton {
                if let onEnded { onEnded() } else { dismiss() }
            }
            ScreenCaption()
        }
    }
}
