import SwiftUI

/// Pixel art on a surface. Draws the dim outline while the display is in Always-On.
struct SurfaceArt: View {
    let rows: [String]
    var greenScreen = false

    @Environment(\.isLuminanceReduced) private var dimmed

    var body: some View {
        PixelGrid(rows: rows, greenScreen: greenScreen, outline: dimmed)
    }

    /// The lock shown where the lifetime unlock is needed.
    static let lock: [String] = [
        "............",
        "....FFFF....",
        "...F....F...",
        "...F....F...",
        "...F....F...",
        "..FFFFFFFF..",
        "..FFFFFFFF..",
        "..FFF..FFF..",
        "..FFF..FFF..",
        "..FFFFFFFF..",
        "..FFFFFFFF..",
        "............",
    ]
}

/// A row of blocky cells. Decoration only: the words beside it say the same thing.
struct SurfaceMeter: View {
    let progress: Double
    let color: Color
    var cells = 16

    var body: some View {
        let filled = Int((progress * Double(cells)).rounded())
        HStack(spacing: 2) {
            ForEach(0..<cells, id: \.self) { index in
                Rectangle().fill(index < filled ? color : Color.gray.opacity(0.3))
            }
        }
        .frame(height: 7)
        .accessibilityHidden(true)
    }
}

/// The card Siri and Shortcuts show under the spoken line.
struct EmberSnippetView: View {
    let art: [String]
    var greenScreen = false
    let eyebrow: String
    let value: String
    var line: String?
    var meter: Double?
    var tint: SurfaceTint = .ember
    var footnotes: [String] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                SurfaceArt(rows: art, greenScreen: greenScreen)
                    .frame(width: 60, height: 60)
                    .padding(6)
                    .background(Theme.screen(green: greenScreen), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text(eyebrow).font(.pixelLabel(.caption))
                    Text(value)
                        .font(.emberDisplay(34))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if let line {
                        Text(line).font(.emberText(13, relativeTo: .footnote))
                    }
                }
                Spacer(minLength: 0)
            }
            if let meter {
                SurfaceMeter(progress: meter, color: tint.color)
            }
            ForEach(footnotes, id: \.self) { footnote in
                Text(footnote)
                    .font(.emberText(11, relativeTo: .caption2))
                    .foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(Theme.ink)
        .padding()
    }
}

extension EmberSnippetView {
    /// The standard card for the current moment.
    init(surface: EmberSurface, footnotes: [String]? = nil) {
        var line: String? = surface.line
        if surface.state == .stage, let note = surface.note { line = "\(surface.line) · \(note)" }
        let religious = [surface.confirm, surface.exemptions].compactMap { $0 }
        self.init(art: surface.art, greenScreen: surface.green, eyebrow: surface.eyebrow,
                  value: surface.value, line: line, meter: surface.meter, tint: surface.tint,
                  footnotes: footnotes ?? (religious.isEmpty ? [EmberText.caption] : religious))
    }

    static var locked: EmberSnippetView {
        EmberSnippetView(art: SurfaceArt.lock, eyebrow: String(localized: "LOCKED"),
                         value: String(localized: "Unlock"),
                         line: String(localized: "Buttons in the app stay free."),
                         footnotes: [String(localized: "Open EmberState to unlock. The price is shown by the App Store.")])
    }
}
