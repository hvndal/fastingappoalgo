import SwiftUI

struct PresetsView: View {
    @EnvironmentObject private var model: EmberModel
    @Environment(\.dismiss) private var dismiss
    @State private var pending: Preset?

    var body: some View {
        NavigationStack {
            List {
                ForEach(PresetGroup.allCases, id: \.self) { group in
                    Section {
                        ForEach(Presets.all.filter { $0.group == group }) { preset in
                            row(preset)
                        }
                        if group == .custom {
                            Stepper(value: customHours, in: Presets.customHoursRange) {
                                Text("Target: \(model.settings.customHours)h")
                            }
                        }
                    } header: {
                        Text(group.title)
                    } footer: {
                        if group == .withFood {
                            Text("These include food, so the timer phases and reminders do not apply.")
                        }
                    }
                }
                Section {
                    Text("Multi-day dry fasts and water fasts beyond 72 hours are deliberately left out.")
                    Text(EmberText.disclaimer)
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            .navigationTitle("Fasting styles")
            .toolbar { Button("Done") { dismiss() } }
            .alert("Talk to your doctor first", isPresented: Binding(
                get: { pending != nil }, set: { if !$0 { pending = nil } })) {
                Button("I have medical guidance") {
                    if let pending { model.select(pending) }
                    pending = nil
                }
                Button("Cancel", role: .cancel) { pending = nil }
            } message: {
                Text("Fasts longer than a day carry real risks. Stop and get help if you faint, feel confused, or have chest pain or a racing heart.")
            }
        }
    }

    private var customHours: Binding<Int> {
        Binding(get: { model.settings.customHours },
                set: { value in model.update { $0.customHours = value } })
    }

    private func row(_ preset: Preset) -> some View {
        let selected = preset.id == model.selectedMode
        let needsConfirmation = preset.needsDoctorConfirmation
            || (preset.id == Presets.customID && model.settings.customHours > 24)
        return Button {
            if preset.isInfoOnly { return }
            if needsConfirmation { pending = preset } else { model.select(preset) }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.name).font(.headline)
                    Text(preset.blurb).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if preset.isInfoOnly {
                    Image(systemName: "info.circle").foregroundStyle(.secondary)
                } else if selected {
                    Image(systemName: "checkmark").foregroundStyle(Theme.ember)
                }
            }
        }
        .foregroundStyle(.primary)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
