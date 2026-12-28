import SwiftUI

/// Where the religious screens can go.
enum ReligiousRoute: Hashable {
    case ramadan, ramadanSettings, method
    case jewish, jewishFast(JewishFast)
    case others, tradition(ReligiousTradition)
    case custom, customSettings
    case location, cities, about
}

/// The religious fasts: pick a tradition, set the place, see the times. It brings its own
/// navigation stack and needs `EmberModel` in the environment.
struct ReligiousHomeView: View {
    @EnvironmentObject private var model: EmberModel
    @State private var path: [ReligiousRoute] = []
    @State private var opened = false

    var body: some View {
        NavigationStack(path: $path) {
            picker
                .navigationDestination(for: ReligiousRoute.self) { destination($0) }
        }
        .onAppear {
            // A mode that is already on opens on its own screen, with the picker one step back.
            guard !opened else { return }
            opened = true
            path = currentPath
        }
    }

    private var currentPath: [ReligiousRoute] {
        switch ReligiousMode(presetID: model.selectedMode) {
        case .ramadan?: return [.ramadan]
        case .custom?: return [.custom]
        case .jewish(let only)?:
            let status = model.snapshot(at: .now).religious
            let window = status?.open ?? status?.current ?? status?.next
            let fast = only ?? window.flatMap { ReligiousTimes.jewishFast(for: $0, settings: model.religious) }
            return fast.map { [ReligiousRoute.jewish, .jewishFast($0)] } ?? [.jewish]
        case nil: return []
        }
    }

    private var picker: some View {
        ReligiousScreen(title: String(localized: "Religious fasts")) {
            ReligiousHeadline(String(localized: "WHICH FAST?"), size: 40)
            ReligiousNote(String(localized: "Times are worked out on your phone, even offline."))
            row(.ramadan, sprite: SpriteData.crescentLantern, title: String(localized: "Ramadan"),
                subtitle: String(localized: "Dawn to sunset, every day"), isOn: model.selectedMode == ReligiousMode.ramadanID)
            row(.jewish, sprite: SpriteData.twoCandles, title: String(localized: "Jewish fast days"),
                subtitle: String(localized: "Yom Kippur, Tisha B'Av and more"),
                isOn: model.selectedMode == ReligiousMode.jewishFastsID || model.selectedMode == ReligiousMode.yomKippurID)
            row(.others, sprite: SpriteData.sunrise, title: String(localized: "Other traditions"),
                subtitle: String(localized: "Lent, Ekadashi, Navratri and more"), isOn: false)
            row(.custom, sprite: SpriteData.sunset, title: String(localized: "Custom window"),
                subtitle: String(localized: "Pick your own start and end"), isOn: model.selectedMode == ReligiousMode.customWindowID)
        } bottom: {
            NavigationLink(value: ReligiousRoute.about) {
                ReligiousLinkLabel(String(localized: "About these times"))
            }
        }
    }

    private func row(_ route: ReligiousRoute, sprite: [[String]], title: String, subtitle: String,
                     isOn: Bool) -> some View {
        NavigationLink(value: route) {
            ReligiousRow(title: title, subtitle: isOn ? String(localized: "On now · \(subtitle)") : subtitle,
                         icon: sprite, trailing: .chevron, isSelected: isOn)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func destination(_ route: ReligiousRoute) -> some View {
        switch route {
        case .ramadan:
            ReligiousGate(needsHealthCheck: model.selectedMode != ReligiousMode.ramadanID, needsPlace: true,
                          placeDone: finishPlace) {
                if model.selectedMode == ReligiousMode.ramadanID {
                    ReligiousActiveView(mode: .ramadan)
                } else {
                    ReligiousRamadanSetupView()
                }
            }
        case .ramadanSettings:
            ReligiousRamadanSetupView()
        case .method:
            ReligiousMethodView()
        case .jewish:
            ReligiousJewishCalendarView()
        case .jewishFast(let fast):
            ReligiousGate(needsHealthCheck: !ReligiousTimes.follows(fast, selectedMode: model.selectedMode),
                          needsPlace: true, placeDone: finishPlace) {
                ReligiousJewishFastView(fast: fast)
            }
        case .others:
            ReligiousOtherTraditionsView()
        case .tradition(let tradition):
            ReligiousTraditionView(tradition: tradition)
        case .custom:
            let isOn = model.selectedMode == ReligiousMode.customWindowID
            // Setting up does not need a place yet: fixed times work without one.
            ReligiousGate(needsHealthCheck: !isOn,
                          needsPlace: isOn && ReligiousTimes.needsPlace(model.religious.custom),
                          placeDone: finishPlace) {
                if isOn {
                    ReligiousActiveView(mode: .custom)
                } else {
                    ReligiousCustomWindowView()
                }
            }
        case .customSettings:
            ReligiousCustomWindowView()
        case .location:
            ReligiousLocationView(done: finishPlace)
        case .cities:
            ReligiousCityPickerView(done: finishPlace)
        case .about:
            ReligiousAboutView()
        }
    }

    /// Back to the screen that asked for a place.
    private var finishPlace: () -> Void {
        { path.removeAll { $0 == .location || $0 == .cities } }
    }
}
