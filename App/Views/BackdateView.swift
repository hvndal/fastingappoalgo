import SwiftUI

struct BackdateView: View {
    @EnvironmentObject private var model: EmberModel
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date.now.addingTimeInterval(-3600)
    @State private var confirming = false

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Last bite", selection: $date,
                           in: Date.now.addingTimeInterval(-72 * 3600)...Date.now)
                    .datePickerStyle(.graphical)
            }
            .navigationTitle("When did you stop eating?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Set") {
                        if model.backdate(to: date) { dismiss() } else { confirming = true }
                    }
                }
            }
            .onAppear { if let start = model.startTime { date = start } }
            .safeAreaInset(edge: .bottom) {
                if confirming {
                    VStack(spacing: 12) {
                        Text(EmberText.longFastWarning).font(.footnote)
                        HoldToConfirmButton(title: String(localized: "HOLD TO CHANGE"),
                                            accessibilityTitle: String(localized: "Change the start time")) {
                            model.backdate(to: date, confirmed: true)
                            dismiss()
                        }
                    }
                    .padding(20)
                    .background(Theme.card)
                }
            }
        }
    }
}
