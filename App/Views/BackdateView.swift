import SwiftUI

struct BackdateView: View {
    @EnvironmentObject private var model: EmberModel
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date.now.addingTimeInterval(-3600)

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
                        model.backdate(to: date)
                        dismiss()
                    }
                }
            }
            .onAppear { if let start = model.startTime { date = start } }
        }
    }
}
