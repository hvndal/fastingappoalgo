import SwiftUI

extension EmberModel {
    /// Switches a religious or custom mode on and asks once to send its reminders.
    func startReligiousMode(_ presetID: String) {
        select(Presets.preset(id: presetID))
        allowReligiousReminders()
    }

    func stopReligiousMode() {
        select(Presets.preset(id: Presets.openID))
    }

    /// Reminders are planned again once the permission is answered.
    func allowReligiousReminders() {
        Task {
            _ = await NotificationScheduler.requestAuthorization()
            await FastController.refresh()
        }
    }

    func religiousReminder(_ keyPath: WritableKeyPath<ReligiousSettings, Bool>) -> Binding<Bool> {
        Binding(get: { self.religious[keyPath: keyPath] },
                set: { on in
                    self.updateReligious { $0[keyPath: keyPath] = on }
                    if on { self.allowReligiousReminders() }
                })
    }
}

/// The row that shows the chosen place and leads to changing it.
struct ReligiousPlaceRow: View {
    @EnvironmentObject private var model: EmberModel

    var body: some View {
        NavigationLink(value: ReligiousRoute.location) {
            ReligiousRow(title: String(localized: "Place"), subtitle: subtitle, trailing: .chevron)
        }
        .buttonStyle(.plain)
    }

    private var subtitle: String {
        guard let place = model.religious.place else { return String(localized: "Not set") }
        return place.country.isEmpty ? place.name : "\(place.name), \(place.country)"
    }
}

struct ReligiousRamadanSetupView: View {
    @EnvironmentObject private var model: EmberModel
    @Environment(\.dismiss) private var dismiss

    private var isOn: Bool { model.selectedMode == ReligiousMode.ramadanID }

    var body: some View {
        ReligiousScreen(title: String(localized: "Ramadan")) {
            ReligiousPixelWindow(frames: SpriteData.crescentLantern)
            ReligiousHeadline(String(localized: "DAWN TO SUNSET"))
            ReligiousNote(String(localized: "Suhoor ends at dawn. Iftar is at sunset."))
            ReligiousPlaceRow()
            NavigationLink(value: ReligiousRoute.method) {
                ReligiousRow(title: String(localized: "Calculation method"),
                             subtitle: model.religious.method.title, trailing: .chevron)
            }
            .buttonStyle(.plain)
            ReligiousToggleRow(title: String(localized: "Suhoor reminder"),
                               subtitle: String(localized: "45 minutes before dawn"),
                               isOn: model.religiousReminder(\.startReminder))
            ReligiousToggleRow(title: String(localized: "Iftar reminder"),
                               subtitle: String(localized: "At sunset"),
                               isOn: model.religiousReminder(\.endReminder))
            moonSighting
        } bottom: {
            if isOn {
                ReligiousButton(title: String(localized: "TURN OFF RAMADAN MODE"), isPrimary: false) {
                    model.stopReligiousMode()
                    dismiss()
                }
            } else {
                ReligiousButton(title: String(localized: "START RAMADAN MODE")) {
                    model.startReligiousMode(ReligiousMode.ramadanID)
                }
                .disabled(model.religious.place == nil)
            }
        }
    }

    /// The month is computed; a local sighting can move it by a day.
    private var moonSighting: some View {
        VStack(alignment: .leading, spacing: 6) {
            ReligiousLabel(String(localized: "MOON SIGHTING"))
            ReligiousChoices(options: [(-1, String(localized: "A day earlier")),
                                       (0, String(localized: "As computed")),
                                       (1, String(localized: "A day later"))],
                             selected: model.religious.ramadanDayOffset) { offset in
                model.updateReligious { $0.ramadanDayOffset = offset }
            }
            if let next = ReligiousSchedule.windows(.ramadan, settings: model.religious,
                                                    endingAfter: .now, limit: 1).first {
                ReligiousNote(String(localized: "Next dawn to sunset fast: \(ReligiousTimes.day(next.start, model.religious))"))
            }
        }
        .padding(.top, 4)
    }
}

struct ReligiousMethodView: View {
    @EnvironmentObject private var model: EmberModel

    var body: some View {
        ReligiousScreen(title: String(localized: "Method")) {
            ReligiousNote(String(localized: "Pick the one your mosque uses. Each works out dawn a little differently."))
            ForEach(PrayerMethod.allCases, id: \.self) { method in
                Button {
                    model.updateReligious { $0.method = method }
                } label: {
                    ReligiousRow(title: method.title, subtitle: method.blurb,
                                 isSelected: method == model.religious.method)
                }
                .buttonStyle(.plain)
            }
            ReligiousCard(title: String(localized: "Not sure?"),
                          text: String(localized: "Ask your mosque. You can change this at any time."))
        }
    }
}

struct ReligiousCustomWindowView: View {
    @EnvironmentObject private var model: EmberModel
    @Environment(\.dismiss) private var dismiss

    private enum Choice: Hashable { case sunrise, sunset, nightfall, time }

    private var isOn: Bool { model.selectedMode == ReligiousMode.customWindowID }
    private var custom: CustomWindow { model.religious.custom }
    private var missingPlace: Bool { model.religious.place == nil && ReligiousTimes.needsPlace(custom) }

    var body: some View {
        ReligiousScreen(title: String(localized: "Your window"), spacing: 12) {
            ReligiousSunTrack(sky: .at(.now, place: model.religious.place))
            anchorPicker(String(localized: "STARTS"), \.start,
                         options: [(.sunrise, String(localized: "Sunrise")),
                                   (.sunset, String(localized: "Sunset")),
                                   (.time, String(localized: "A time"))],
                         defaultMinutes: 6 * 60)
            anchorPicker(String(localized: "ENDS"), \.end,
                         options: [(.sunset, String(localized: "Sunset")),
                                   (.nightfall, String(localized: "Nightfall")),
                                   (.time, String(localized: "A time"))],
                         defaultMinutes: 18 * 60)
            preview
            ReligiousPlaceRow()
            ReligiousToggleRow(title: String(localized: "No food or water"),
                               subtitle: String(localized: "Turns off drink and salt reminders"),
                               isOn: Binding(get: { custom.isDry },
                                             set: { dry in model.updateReligious { $0.custom.isDry = dry } }))
            ReligiousToggleRow(title: String(localized: "Start reminder"),
                               subtitle: String(localized: "45 minutes before"),
                               isOn: model.religiousReminder(\.startReminder))
            ReligiousToggleRow(title: String(localized: "End reminder"),
                               subtitle: String(localized: "When the window ends"),
                               isOn: model.religiousReminder(\.endReminder))
            ReligiousNote(String(localized: "A window lasts up to about a day."), centered: true)
        } bottom: {
            if isOn {
                ReligiousButton(title: String(localized: "TURN OFF WINDOW"), isPrimary: false) {
                    model.stopReligiousMode()
                    dismiss()
                }
            } else {
                ReligiousButton(title: String(localized: "START WINDOW")) {
                    model.startReligiousMode(ReligiousMode.customWindowID)
                }
                .disabled(missingPlace)
            }
        }
    }

    @ViewBuilder
    private var preview: some View {
        if missingPlace {
            ReligiousCard(title: String(localized: "Where are you?"),
                          text: String(localized: "Sun times need a place. Add one below, or choose set times."))
        } else if let window = ReligiousTimes.todaysWindow(settings: model.religious, now: .now) {
            let length = ReligiousTimes.duration(hours: window.end.timeIntervalSince(window.start) / 3600)
            ReligiousRow(title: title(for: window),
                         subtitle: model.religious.place.map { "\(length) · \($0.name)" } ?? length)
        }
    }

    private func title(for window: FastWindow) -> String {
        let start = ReligiousTimes.time(window.start, model.religious)
        let end = ReligiousTimes.time(window.end, model.religious)
        return ReligiousTimes.daysUntil(window.start, model.religious, now: .now) == 0
            ? String(localized: "Today: \(start) to \(end)")
            : String(localized: "Next: \(start) to \(end)")
    }

    private func anchorPicker(_ label: String, _ keyPath: WritableKeyPath<CustomWindow, WindowAnchor>,
                              options: [(value: Choice, title: String)], defaultMinutes: Int) -> some View {
        let anchor = custom[keyPath: keyPath]
        let selected: Choice
        var minutes: Int?
        switch anchor {
        case .sunrise: selected = .sunrise
        case .sunset: selected = .sunset
        case .nightfall: selected = .nightfall
        case .time(let value):
            selected = .time
            minutes = value
        }
        return VStack(alignment: .leading, spacing: 6) {
            ReligiousLabel(label)
            ReligiousChoices(options: options, selected: selected) { choice in
                let new: WindowAnchor
                switch choice {
                case .sunrise: new = .sunrise
                case .sunset: new = .sunset
                case .nightfall: new = .nightfall
                case .time: new = .time(minutes ?? defaultMinutes)
                }
                model.updateReligious { $0.custom[keyPath: keyPath] = new }
            }
            if let minutes {
                DatePicker(label, selection: clock(keyPath, minutes: minutes), displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .accessibilityLabel(Text(label))
            }
        }
    }

    /// The picker works in wall clock time, stored as minutes after midnight.
    private func clock(_ keyPath: WritableKeyPath<CustomWindow, WindowAnchor>, minutes: Int) -> Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
            },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                let value = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
                model.updateReligious { $0.custom[keyPath: keyPath] = .time(value) }
            })
    }
}
