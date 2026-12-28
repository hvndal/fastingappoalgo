import SwiftUI
import UIKit

/// Light, dark or following the phone.
enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark

    static let key = "appearance"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return String(localized: "System")
        case .light: return String(localized: "Light")
        case .dark: return String(localized: "Dark")
        }
    }

    /// Set on the windows themselves, so sheets and covers follow at once.
    @MainActor
    func apply() {
        let style: UIUserInterfaceStyle
        switch self {
        case .system: style = .unspecified
        case .light: style = .light
        case .dark: style = .dark
        }
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows { window.overrideUserInterfaceStyle = style }
        }
    }
}

/// What sits over the whole app: the break-fast screen after a fast of 36 hours or more is ended.
/// It also applies the chosen appearance. Apply it once, to the root view.
struct EmberRootOverlays: ViewModifier {
    @EnvironmentObject private var model: EmberModel
    @AppStorage(Appearance.key) private var appearance = Appearance.system.rawValue

    func body(content: Content) -> some View {
        content
            .overlay {
                if let hours = model.breakFastHours {
                    BreakFastView(elapsedHours: hours) { model.breakFastHours = nil }
                        .accessibilityAddTraits(.isModal)
                }
            }
            .onChange(of: model.lastEnded) { _, ended in
                // Never offer food and water inside a dry window that is still open.
                guard let ended, ReminderPlan.needsRefeedNote(elapsedHours: ended.elapsedHours),
                      model.snapshot(at: .now).allowsDrinkPrompts else { return }
                model.breakFastHours = ended.elapsedHours
            }
            .onAppear { (Appearance(rawValue: appearance) ?? .system).apply() }
            .onChange(of: appearance) { _, new in (Appearance(rawValue: new) ?? .system).apply() }
    }
}
