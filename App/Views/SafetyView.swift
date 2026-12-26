import SwiftUI

struct SafetyView: View {
    var isOnboarding = false
    @EnvironmentObject private var model: EmberModel

    var body: some View {
        NavigationStack {
            List {
                Section("Check with a doctor before fasting if you") {
                    Text("Are pregnant or breastfeeding")
                    Text("Have type 1 diabetes, or take insulin or diabetes medicine")
                    Text("Have or had an eating disorder")
                    Text("Are under 18")
                    Text("Are older and frail, or have a long-term condition")
                }
                Section("Stop, eat and get help if you") {
                    Text("Faint or nearly faint")
                    Text("Feel confused")
                    Text("Have chest pain or a racing heart")
                    Text("Feel severe weakness")
                }
                Section("About this app") {
                    Text("This is not a medical app. Phases are estimated windows based on elapsed time. Nothing is measured from your body.")
                    Text("Always consult your doctor before making health decisions.")
                }
            }
            .navigationTitle("Before you start")
            .safeAreaInset(edge: .bottom) {
                if isOnboarding {
                    Button {
                        model.acknowledgeSafety()
                    } label: {
                        Text("I understand").font(.headline).frame(maxWidth: .infinity, minHeight: 36)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding()
                    .background(.bar)
                }
            }
        }
        .interactiveDismissDisabled(isOnboarding)
    }
}
