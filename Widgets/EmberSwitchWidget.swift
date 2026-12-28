import AppIntents
import SwiftUI
import WidgetKit

/// The medium widget with the two switches. "I ate" is a one-tap button only while the shared
/// guard would allow it; otherwise it opens the app.
struct EmberSwitchWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "EmberSwitchWidget", provider: EmberProvider()) { entry in
            Group {
                if entry.unlocked {
                    SwitchWidgetView(surface: entry.surface)
                } else {
                    LockedWidgetView()
                }
            }
            .containerBackground(for: .widget) { Theme.card }
        }
        .configurationDisplayName("Ate / Not eating")
        .description("Switch from the Home Screen. A long fast is only ended in the app.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

/// Where an "I ate" that needs a confirmation sends the user.
enum EmberLink {
    static let ate = URL(string: "emberstate://ate")!
}

struct SwitchWidgetView: View {
    let surface: EmberSurface

    private var snapshot: EmberSnapshot { surface.snapshot }

    /// A long fast takes a hold, and ending a dry window early is confirmed, both in the app.
    private var asksFirst: Bool {
        snapshot.requiresEndConfirmation || (snapshot.isDry && surface.state == .countdown)
    }

    var body: some View {
        HStack(spacing: 12) {
            WidgetScreen(green: surface.green) {
                VStack(spacing: 2) {
                    // Marked as out of date by the system while a tapped button reloads.
                    SurfaceArt(rows: surface.art, greenScreen: surface.green)
                        .widgetAccentable()
                        .invalidatableContent()
                    surface.liveValue
                        .font(.emberDisplay(26, relativeTo: nil))
                        .monospacedDigit()
                        .multilineTextAlignment(.center)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .invalidatableContent()
                    Text(surface.eyebrow)
                        .font(.emberPixel(11, relativeTo: nil))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .invalidatableContent()
                    if surface.confirm != nil {
                        Text("Confirm locally")
                            .font(.emberText(10, relativeTo: nil))
                    }
                }
                .foregroundStyle(Theme.glassText)
            }
            .accessibilityElement(children: .combine)
            VStack(spacing: 8) {
                ate
                Button(intent: ToggleFastIntent(value: true)) {
                    face(String(localized: "NOT EATING"), current: snapshot.isFasting,
                         hint: snapshot.isFasting ? String(localized: "NOW") : String(localized: "TAP"))
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(12)
    }

    @ViewBuilder private var ate: some View {
        let title = String(localized: "I ATE")
        if !snapshot.isFasting {
            face(title, current: true, hint: String(localized: "NOW"))
        } else if asksFirst {
            Link(destination: EmberLink.ate) {
                face(title, current: false, hint: String(localized: "OPENS APP"))
            }
        } else {
            Button(intent: ToggleFastIntent(value: false)) {
                face(title, current: false, hint: String(localized: "TAP"))
            }
            .buttonStyle(.plain)
        }
    }

    private func face(_ title: String, current: Bool, hint: String) -> some View {
        VStack(spacing: 2) {
            Text(hint).font(.emberPixel(11, relativeTo: nil))
            Text(title).font(.emberPixel(14, bold: true, relativeTo: nil))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .foregroundStyle(current ? Theme.onEmber : Theme.cream)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(current ? Theme.ember : Theme.earth, in: RoundedRectangle(cornerRadius: 12))
        .widgetAccentable(current)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(current ? .isSelected : [])
    }
}
