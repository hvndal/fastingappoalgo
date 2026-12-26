import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: EmberModel
    @EnvironmentObject private var purchases: PurchaseManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Last meal was carb-heavy", isOn: Binding(
                        get: { model.heavyCarbs }, set: { model.setHeavyCarbs($0) }))
                } footer: {
                    Text("Shifts fat burn and later phases back by 3 hours.")
                }

                Section("Reminders") {
                    Toggle("Phase changes", isOn: setting(\.phaseAlerts))
                    Toggle("Electrolytes", isOn: setting(\.electrolytes))
                    if model.settings.electrolytes {
                        NavigationLink("Ping times") { PingTimesView() }
                            .disabled(!purchases.isUnlocked)
                    }
                }

                Section("Look and feel") {
                    Toggle("Ember buddy", isOn: setting(\.buddy))
                    Toggle("Chiptune sounds", isOn: setting(\.sounds))
                    Toggle("Green handheld screen", isOn: setting(\.greenScreen))
                        .disabled(!purchases.isUnlocked)
                }

                Section("Lifetime Unlock") {
                    if purchases.isUnlocked {
                        Label("Unlocked. Thank you!", systemImage: "checkmark.seal.fill")
                        NavigationLink("Timeline wallpaper") { WallpaperView() }
                    } else {
                        Text("Live Activity, widgets and StandBy, Siri and the Action button, timeline wallpaper, green screen and custom ping times. One payment.")
                            .font(.callout)
                        Button {
                            Task { await purchases.purchase() }
                        } label: {
                            if let price = purchases.product?.displayPrice {
                                Text("Unlock for \(price)")
                            } else {
                                Text("Unlock")
                            }
                        }
                    }
                    Button("Restore Purchases") { Task { await purchases.restore() } }
                }
                .disabled(purchases.isWorking)

                Section {
                    NavigationLink("Safety notes") { SafetyView() }
                } footer: {
                    Text(EmberText.disclaimer)
                }
            }
            .navigationTitle("Settings")
            .toolbar { Button("Done") { dismiss() } }
            .alert(purchases.message ?? "", isPresented: Binding(
                get: { purchases.message != nil }, set: { if !$0 { purchases.message = nil } })) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    private func setting(_ keyPath: WritableKeyPath<EmberSettings, Bool>) -> Binding<Bool> {
        Binding(get: { model.settings[keyPath: keyPath] },
                set: { value in model.update { $0[keyPath: keyPath] = value } })
    }
}

struct PingTimesView: View {
    @EnvironmentObject private var model: EmberModel

    var body: some View {
        Form {
            Section {
                ForEach(ReminderOptions.selectableElectrolyteHours, id: \.self) { hour in
                    Toggle("At \(hour)h", isOn: Binding(
                        get: { model.settings.electrolyteHours.contains(hour) },
                        set: { on in
                            model.update {
                                $0.electrolyteHours.removeAll { $0 == hour }
                                if on { $0.electrolyteHours.append(hour) }
                            }
                        }))
                }
            } footer: {
                Text("Skip extra salt if you have blood pressure, kidney or heart problems.")
            }
        }
        .navigationTitle("Ping times")
    }
}
