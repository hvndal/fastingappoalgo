import SwiftUI

/// What the home screen can open.
enum HomeSheet: String, Identifiable {
    case settings, backdate, rightNow, whenToStop, unwell, religious
    var id: String { rawValue }
}

/// What a tap on the home screen can do. Ending always goes through `choose`, which keeps the
/// long-fast and dry-window confirmations in one place.
struct HomeActions {
    /// `true` is "Not eating". Returns false when nothing changed.
    let choose: (Bool) -> Bool
    let open: (HomeSheet) -> Void
    let undo: () -> Void
}

extension View {
    /// The readout cross-fades when the timer starts or stops, and for nothing else: the minutes
    /// tick over, and caution cards and links change, at once.
    func homeReadoutFade(_ isFasting: Bool) -> some View {
        ZStack(alignment: .leading) {
            self.id(isFasting)
                .transition(.opacity)
        }
        .animation(EmberMotion.fading, value: isFasting)
    }
}

/// Wordmark and settings.
struct HomeHeader: View {
    let color: Color
    let openSettings: () -> Void

    private var wordmark: String {
        let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
        return (name ?? "EmberState").localizedUppercase
    }

    var body: some View {
        HStack(spacing: 12) {
            Text(verbatim: wordmark)
                .font(.emberPixel(16, bold: true, relativeTo: .headline))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Button(action: openSettings) {
                PixelGear()
                    .frame(width: 22, height: 22)
                    .frame(width: 44, height: 44)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.line))
                    .contentShape(Rectangle())
            }
            .buttonStyle(EmberPressStyle())
            .accessibilityLabel(Text("Settings"))
        }
    }
}

/// The 11 x 11 gear from the design, in 2pt cells.
private struct PixelGear: View {
    private static let rows = [
        ".....#.....", ".##.###.##.", ".#########.", "..###.###..", ".###...###.", "####...####",
        ".###...###.", "..###.###..", ".#########.", ".##.###.##.", ".....#.....",
    ]

    var body: some View {
        Canvas { context, size in
            let side = size.width / CGFloat(Self.rows.count)
            var cells: [CGRect] = []
            for (y, row) in Self.rows.enumerated() {
                for (x, cell) in row.enumerated() where cell == "#" {
                    cells.append(CGRect(x: CGFloat(x) * side, y: CGFloat(y) * side, width: side, height: side))
                }
            }
            context.fillCells(cells, Theme.ink)
        }
        .accessibilityHidden(true)
    }
}

/// An underlined text link with a 44pt target.
struct HomeLink: View {
    let title: String
    let color: Color
    var fill = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.emberText(16, weight: .semibold))
                .underline()
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(color)
                .frame(minWidth: 44, maxWidth: fill ? .infinity : nil, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Always-On and other dimmed states: black, the outline of the art, the time and the stage.
struct HomeDimmedView: View {
    let state: HomeState

    var body: some View {
        VStack(spacing: 16) {
            PixelGrid(rows: state.station.frame(0, morph: state.morph), outline: true)
                .frame(width: 144, height: 144)
            Text(state.numeral)
                .font(.emberDisplay(72, relativeTo: nil))
                .accessibilityLabel(Text(state.spokenNumeral))
            if state.isFasting {
                Text(state.chip.name)
                    .font(.emberPixel(16, bold: true, relativeTo: .headline))
            }
        }
        .foregroundStyle(Color.white.opacity(0.7))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
    }
}
