import CoreLocation
import SwiftUI
import UIKit

/// Reads the device's position once, only when asked to. Nothing is tracked and nothing
/// leaves the phone.
@MainActor
final class ReligiousLocationReader: NSObject, ObservableObject, CLLocationManagerDelegate {
    enum Status: Equatable { case idle, reading, denied, failed }

    @Published private(set) var state = Status.idle
    /// Set once a position has been read.
    @Published private(set) var place: Place?

    private let manager = CLLocationManager()
    /// True between the user's tap and the answer.
    private var wanted = false

    override init() {
        super.init()
        manager.delegate = self
        // Sun times do not change within a few kilometres.
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted {
            state = .denied
        }
    }

    func read() {
        wanted = true
        place = nil
        handle(manager.authorizationStatus)
    }

    private func handle(_ status: CLAuthorizationStatus) {
        switch status {
        case .notDetermined:
            guard wanted else { return }
            state = .reading
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            if wanted {
                state = .reading
                manager.requestLocation()
            } else if state == .denied {
                // Turned on in Settings: offer the button again, but do not read unasked.
                state = .idle
            }
        default:
            wanted = false
            state = .denied
        }
    }

    private func found(latitude: Double, longitude: Double) {
        guard wanted else { return }
        wanted = false
        state = .idle
        place = Self.place(latitude: latitude, longitude: longitude)
    }

    private func failed() {
        guard wanted else { return }
        wanted = false
        state = manager.authorizationStatus == .denied ? .denied : .failed
    }

    /// Named after a listed city when one is close, as there is no network to look the name up.
    /// The position is kept to about a kilometre and follows the device's time zone.
    private static func place(latitude: Double, longitude: Double) -> Place {
        let here = Coordinate(latitude: (latitude * 100).rounded() / 100,
                              longitude: (longitude * 100).rounded() / 100)
        let position = CLLocation(latitude: latitude, longitude: longitude)
        func distance(to city: Place) -> CLLocationDistance {
            position.distance(from: CLLocation(latitude: city.coordinate.latitude,
                                               longitude: city.coordinate.longitude))
        }
        if let nearest = Cities.all.min(by: { distance(to: $0) < distance(to: $1) }),
           distance(to: nearest) < 50_000 {
            return Place(name: String(localized: "Near \(nearest.name)"), regionCode: nearest.regionCode,
                         coordinate: here)
        }
        return Place(name: String(localized: "My location"), coordinate: here)
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in handle(status) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let coordinate = locations.last?.coordinate else { return }
        let latitude = coordinate.latitude
        let longitude = coordinate.longitude
        Task { @MainActor in found(latitude: latitude, longitude: longitude) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in failed() }
    }
}

/// The primer before the permission alert, and what to do when location is off.
struct ReligiousLocationView: View {
    /// Called once a place is set, to go back to the screen that needed it.
    let done: () -> Void

    @EnvironmentObject private var model: EmberModel
    @Environment(\.openURL) private var openURL
    @StateObject private var reader = ReligiousLocationReader()

    init(done: @escaping () -> Void) { self.done = done }

    var body: some View {
        ReligiousScreen(title: String(localized: "Your location")) {
            if reader.state == .denied {
                denied
            } else {
                primer
            }
        } bottom: {
            if reader.state == .denied {
                pickCity(isPrimary: true)
                ReligiousButton(title: String(localized: "OPEN SETTINGS"), isPrimary: false) {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            } else {
                ReligiousButton(title: reader.state == .reading ? String(localized: "READING…")
                                    : String(localized: "USE MY LOCATION")) {
                    reader.read()
                }
                .disabled(reader.state == .reading)
                pickCity(isPrimary: false)
            }
        }
        .onChange(of: reader.place) { _, place in
            guard let place else { return }
            model.updateReligious { $0.place = place }
            done()
        }
    }

    @ViewBuilder
    private var primer: some View {
        ReligiousPixelWindow(frames: SpriteData.sunset)
        ReligiousHeadline(String(localized: "FIND DAWN AND SUNSET"))
        ReligiousNote(String(localized: "EmberState reads your location once to work out today's times. Nothing is sent anywhere."))
        ReligiousNumberedRow(number: 1, text: String(localized: "Read once, never tracked"), strong: true)
        ReligiousNumberedRow(number: 2, text: String(localized: "Kept only on this phone"), strong: true)
        ReligiousNumberedRow(number: 3, text: String(localized: "Works offline after that"), strong: true)
        if reader.state == .failed {
            ReligiousCard(title: String(localized: "No position yet"),
                          text: String(localized: "Your location could not be read. Try again, or pick a city."))
                .screenFadeIn()
        }
    }

    @ViewBuilder
    private var denied: some View {
        ReligiousPixelWindow(frames: SpriteData.nightStars)
        ReligiousHeadline(String(localized: "NO LOCATION? NO PROBLEM"))
        ReligiousNote(String(localized: "Pick a city instead. The times are worked out the same way, on your phone."))
        ReligiousCard(title: String(localized: "Location is off"),
                      text: String(localized: "You can turn it on any time in Settings. We never ask again on our own."))
            .screenFadeIn()
    }

    private func pickCity(isPrimary: Bool) -> some View {
        NavigationLink(value: ReligiousRoute.cities) {
            ReligiousButtonLabel(title: String(localized: "PICK A CITY"), isPrimary: isPrimary)
        }
        .buttonStyle(ReligiousPressStyle())
    }
}

/// Cities that ship with the app, so no network or permission is needed.
struct ReligiousCityPickerView: View {
    let done: () -> Void

    @EnvironmentObject private var model: EmberModel
    @State private var query = ""
    @FocusState private var searching: Bool

    init(done: @escaping () -> Void) { self.done = done }

    var body: some View {
        let results = Cities.search(query)
        let typing = !query.trimmingCharacters(in: .whitespaces).isEmpty
        ReligiousScreen(title: String(localized: "Pick a city")) {
            searchField
            LazyVStack(spacing: 8) {
                if !typing {
                    ReligiousLabel(String(localized: "SUGGESTED"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                ForEach(results, id: \.name) { city in
                    let isSelected = city.name == model.religious.place?.name
                        && city.regionCode == model.religious.place?.regionCode
                    Button {
                        model.updateReligious { $0.place = city }
                        done()
                    } label: {
                        ReligiousRow(title: city.name, subtitle: city.country,
                                     trailing: typing && !isSelected ? .chevron : .plain, isSelected: isSelected)
                    }
                    .buttonStyle(.plain)
                }
            }
            if results.isEmpty {
                ReligiousNote(String(localized: "No city matches. Try a larger city nearby."), centered: true)
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            ReligiousGlyph(rows: ReligiousGlyph.search, color: Theme.muted)
                .frame(width: 16, height: 16)
            TextField(String(localized: "Search cities"), text: $query)
                .font(.emberText(16, relativeTo: .body))
                .focused($searching)
                .autocorrectionDisabled()
                .submitLabel(.done)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
        .religiousCard(border: searching ? Theme.ember : Theme.line, width: searching ? 2 : 1)
        .contentShape(Rectangle())
        .onTapGesture { searching = true }
    }
}
