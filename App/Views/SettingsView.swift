import SwiftUI

/// Presented as a sheet from the home screen; it brings its own navigation stack.
struct SettingsView: View {
    var body: some View {
        NavigationStack { SettingsScreen() }
    }
}

private struct SettingsScreen: View {
    @EnvironmentObject private var model: EmberModel
    @EnvironmentObject private var purchases: PurchaseManager
    @AppStorage(Appearance.key) private var appearance = Appearance.system.rawValue
    @AppStorage(Haptics.enabledKey) private var haptics = true
    @State private var sheet: Sheet?

    private enum Sheet: String, Identifiable {
        case religious, location
        var id: String { rawValue }
    }

    var body: some View {
        ScreenScaffold(String(localized: "Settings")) {
            fasting
            reminders
            lastMeal
            soundAndFeel
            look
            religious
            extras
            help
            purchase
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .religious: ReligiousHomeView()
            case .location: LocationSheet()
            }
        }
    }

    // MARK: Sections

    @ViewBuilder
    private var fasting: some View {
        ScreenEyebrow(String(localized: "FASTING"))
        link(String(localized: "Fasting style"), detail: styleDetail) { StylesList() }
    }

    @ViewBuilder
    private var reminders: some View {
        ScreenEyebrow(String(localized: "REMINDERS"))
        SettingToggle(title: String(localized: "Phase alerts"),
                      detail: String(localized: "Silent, at \(hour(.fatBurn)), \(hour(.ketosis)) and \(hour(.deep)) hours"),
                      isOn: reminderSetting(\.phaseAlerts))
        SettingToggle(title: String(localized: "Electrolyte pings"),
                      detail: PingsView.summary(model: model, unlocked: purchases.isUnlocked),
                      isOn: reminderSetting(\.electrolytes))
        link(String(localized: "Ping times"),
             detail: purchases.isUnlocked && model.settings.electrolyteHours != ReminderOptions.defaultElectrolyteHours
                ? String(localized: "Your own") : String(localized: "Defaults")) { PingsView() }
    }

    @ViewBuilder
    private var lastMeal: some View {
        ScreenEyebrow(String(localized: "YOUR LAST MEAL"))
        SettingToggle(title: String(localized: "Carb-heavy last meal"),
                      detail: String(localized: "Fat burn \(heavyHour(.fatBurn))h, ketosis \(heavyHour(.ketosis))h"),
                      isOn: Binding(get: { model.heavyCarbs }, set: { model.setHeavyCarbs($0) }))
    }

    @ViewBuilder
    private var soundAndFeel: some View {
        ScreenEyebrow(String(localized: "SOUND AND FEEL"))
        SettingToggle(title: String(localized: "Chiptune blip"),
                      detail: String(localized: "When the phase changes"),
                      isOn: setting(\.sounds))
        SettingToggle(title: String(localized: "Haptics"),
                      detail: String(localized: "On key presses and changes"),
                      isOn: $haptics)
        SettingToggle(title: String(localized: "Ember buddy"),
                      detail: String(localized: "A tiny friend that changes with you"),
                      isOn: setting(\.buddy))
    }

    @ViewBuilder
    private var look: some View {
        ScreenEyebrow(String(localized: "LOOK"))
        Picker("Appearance", selection: $appearance) {
            ForEach(Appearance.allCases) { Text($0.title).tag($0.rawValue) }
        }
        .pickerStyle(.segmented)
        if purchases.isUnlocked {
            SettingToggle(title: String(localized: "Green screen skin"),
                          detail: String(localized: "Handheld-style glass"),
                          isOn: setting(\.greenScreen))
        } else {
            locked(String(localized: "Green screen skin"), detail: String(localized: "Handheld-style glass"))
        }
    }

    @ViewBuilder
    private var religious: some View {
        ScreenEyebrow(String(localized: "RELIGIOUS FASTS"))
        button(String(localized: "Religious fasts"),
               detail: String(localized: "Times are worked out on your phone")) { sheet = .religious }
        button(String(localized: "Location"),
               detail: model.religious.place?.name ?? String(localized: "Not set")) { sheet = .location }
        link(String(localized: "Calculation method"), detail: model.religious.method.title) {
            ReligiousMethodView()
        }
    }

    @ViewBuilder
    private var extras: some View {
        ScreenEyebrow(purchases.isUnlocked ? String(localized: "UNLOCKED") : String(localized: "PART OF UNLOCK"))
        extra(String(localized: "Live Activity"),
              locked: String(localized: "On the Lock Screen"),
              unlocked: String(localized: "Up to 8 hours at a time")) { LiveActivityHelpView() }
        extra(String(localized: "Widgets and StandBy"),
              locked: String(localized: "Glance without opening"),
              unlocked: String(localized: "How to add one")) { WidgetHelpView() }
        extra(String(localized: "Siri and Action button"),
              locked: String(localized: "Also Control Center"),
              unlocked: String(localized: "Phrases and setup")) { SiriHelpView() }
        extra(String(localized: "Timeline wallpaper"),
              locked: String(localized: "Phase times on your screen"),
              unlocked: String(localized: "Preview and Shortcut")) { WallpaperView() }
    }

    @ViewBuilder
    private var help: some View {
        ScreenEyebrow(String(localized: "HELP"))
        link(String(localized: "Safety notes"),
             detail: String(localized: "When to ask a doctor or stop")) { SafetyView() }
        link(String(localized: "When to stop"),
             detail: String(localized: "The signs that mean end your fast")) { WhenToStopView() }
        link(String(localized: "What's happening"),
             detail: String(localized: "Hour by hour, estimated")) { WhatsHappeningView() }
        link(String(localized: "Salt and water"),
             detail: String(localized: "What, when, who should skip")) { ElectrolytesView() }
        link(String(localized: "About"), detail: String(localized: "Not a medical app")) { AboutView() }
    }

    @ViewBuilder
    private var purchase: some View {
        ScreenEyebrow(String(localized: "PURCHASE"))
        if purchases.isUnlocked {
            link(String(localized: "Unlocked. Thank you!"),
                 detail: String(localized: "Everything is unlocked")) { UnlockView() }
        } else {
            NavigationLink { UnlockView() } label: {
                if let price = purchases.product?.displayPrice {
                    Text("SEE UNLOCK · \(price)")
                } else {
                    Text("SEE UNLOCK")
                }
            }
            .buttonStyle(ScreenButtonStyle())
            NavigationLink { UnlockView(restoresOnAppear: true) } label: {
                Text("RESTORE PURCHASES")
            }
            .buttonStyle(ScreenButtonStyle(primary: false))
            ScreenCaption(text: String(localized: "Price shown by the App Store. One-time, no subscription."))
        }
        ScreenCaption()
    }

    // MARK: Rows

    private var styleDetail: String {
        let preset = Presets.preset(id: model.selectedMode)
        guard let target = Presets.targetHours(id: preset.id, customHours: model.settings.customHours)
        else { return preset.name }
        return "\(preset.name) · \(target)h"
    }

    private func link<Destination: View>(_ title: String, detail: String,
                                         @ViewBuilder to destination: @escaping () -> Destination) -> some View {
        NavigationLink(destination: destination) {
            ScreenRow(title, detail: detail) { ScreenChevron() }
        }
        .buttonStyle(EmberPressStyle())
    }

    private func button(_ title: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ScreenRow(title, detail: detail) { ScreenChevron() }
        }
        .buttonStyle(EmberPressStyle())
    }

    private func locked(_ title: String, detail: String) -> some View {
        NavigationLink { UnlockView() } label: {
            ScreenRow(title, detail: detail) { ScreenLockBadge() }
        }
        .buttonStyle(EmberPressStyle())
    }

    @ViewBuilder
    private func extra<Destination: View>(_ title: String, locked lockedDetail: String, unlocked: String,
                                          @ViewBuilder to destination: @escaping () -> Destination) -> some View {
        if purchases.isUnlocked {
            link(title, detail: unlocked, to: destination)
        } else {
            locked(title, detail: lockedDetail)
        }
    }

    // MARK: Values

    private func hour(_ phase: FastingPhase) -> Int {
        Int(PhaseEngine.startHour(of: phase, heavyCarbs: model.heavyCarbs))
    }

    private func heavyHour(_ phase: FastingPhase) -> Int {
        Int(PhaseEngine.startHour(of: phase, heavyCarbs: true))
    }

    private func setting(_ keyPath: WritableKeyPath<EmberSettings, Bool>) -> Binding<Bool> {
        Binding(get: { model.settings[keyPath: keyPath] },
                set: { value in model.update { $0[keyPath: keyPath] = value } })
    }

    private func reminderSetting(_ keyPath: WritableKeyPath<EmberSettings, Bool>) -> Binding<Bool> {
        Binding(get: { model.settings[keyPath: keyPath] },
                set: { value in
                    model.update { $0[keyPath: keyPath] = value }
                    if value { PingsView.allowNotifications() }
                })
    }
}

/// A switch in a card.
struct SettingToggle: View {
    let title: String
    let detail: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.emberText(16, weight: .semibold))
                Text(detail).font(.emberText(14)).foregroundStyle(Theme.muted)
            }
        }
        .tint(Theme.ember)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 60)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.line))
    }
}

/// Changing the place for religious times: the phone's position, read once, or a city.
private struct LocationSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ReligiousLocationView(done: { dismiss() })
                .navigationDestination(for: ReligiousRoute.self) { _ in
                    ReligiousCityPickerView(done: { dismiss() })
                }
        }
    }
}
