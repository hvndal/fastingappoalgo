import SwiftUI
import UIKit

/// The night and sunset skies need a light status bar even when the phone is in light mode.
/// iOS only offers that through the window's style, so the window goes dark while the bare home
/// screen shows, and the views are told to keep the colours the user chose.
struct HomeStatusBar: ViewModifier {
    /// The sky behind the status bar is dark.
    let darkSky: Bool
    /// A sheet or cover is up: leave the window alone so it looks as the user chose.
    let covered: Bool

    @AppStorage(Appearance.key) private var appearance = Appearance.system.rawValue
    @Environment(\.colorScheme) private var colorScheme

    private var chosen: ColorScheme {
        switch Appearance(rawValue: appearance) ?? .system {
        case .light: return .light
        case .dark: return .dark
        case .system:
            // The scene keeps the phone's own style while the window is overridden.
            let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
            return scene?.traitCollection.userInterfaceStyle == .dark ? .dark : .light
        }
    }

    private var overriding: Bool { darkSky && !covered && chosen == .light }

    func body(content: Content) -> some View {
        content
            .environment(\.colorScheme, overriding ? .light : colorScheme)
            .onChange(of: overriding, initial: true) { _, on in apply(on) }
            .onChange(of: appearance) { _, _ in apply(overriding) }
    }

    @MainActor
    private func apply(_ dark: Bool) {
        guard dark else {
            (Appearance(rawValue: appearance) ?? .system).apply()
            return
        }
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows { window.overrideUserInterfaceStyle = .dark }
        }
    }
}
