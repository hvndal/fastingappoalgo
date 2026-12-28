import SwiftUI
import UIKit

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    init(light: UInt32, dark: UInt32) {
        #if os(watchOS)
        // The watch is always dark.
        self.init(hex: dark)
        #else
        self.init(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
        #endif
    }
}

enum Theme {
    static let paper = Color(light: 0xF3EDE1, dark: 0x141211)
    static let card = Color(light: 0xFBF7EE, dark: 0x221F1D)
    static let ink = Color(light: 0x1F1C1A, dark: 0xF3EDE1)
    static let muted = Color(light: 0x6E6258, dark: 0xA99E92)
    static let ember = Color(hex: 0xE8742F)
    static let glass = Color(hex: 0x1F1C1A)
    static let glassText = Color(hex: 0xE9DCC3)
    static let pocketGlass = Color(hex: 0x14240F)

    static let line = Color(light: 0xDDD3C2, dark: 0x3A3431)
    static let emberText = Color(light: 0x9C4410, dark: 0xF59A5B)
    static let onEmber = Color(hex: 0x1F1C1A)
    static let danger = Color(light: 0xA32D1B, dark: 0xFF957C)

    // Home v2: drawn on the night earth, so the same in light and dark.
    static let gold = Color(hex: 0xFFD873)
    static let cream = Color(hex: 0xF6F4EA)
    static let trackFill = Color(hex: 0x14110F)
    static let trackBorder = Color(hex: 0x968676)
    static let askRed = Color(hex: 0xFF957C)
    static let earth = Color(hex: 0x3D3632)
    static let holdFill = Color(hex: 0xA8462A)

    /// Stage swatch on paper and cards.
    static func color(for phase: FastingPhase) -> Color {
        switch phase {
        case .fed: return Color(hex: 0xE8A33D)
        case .settling: return Color(light: 0xA8462A, dark: 0xC4603F)
        case .fatBurn: return Color(hex: 0xEF7B2D)
        case .ketosis: return Color(light: 0x1C6FA8, dark: 0x2FD4E8)
        case .deep: return Color(light: 0x6568AD, dark: 0xC9CCD6)
        }
    }

    /// Trail colour on the dark earth of the home screen.
    static func trailColor(for phase: FastingPhase) -> Color {
        switch phase {
        case .fed: return Color(hex: 0xE8A33D)
        case .settling: return Color(hex: 0xC4603F)
        case .fatBurn: return Color(hex: 0xEF7B2D)
        case .ketosis: return Color(hex: 0x2FD4E8)
        case .deep: return Color(hex: 0xC9CCD6)
        }
    }

    static func screen(green: Bool) -> Color { green ? pocketGlass : glass }

    /// Maps a sprite color onto a four-shade green handheld screen by brightness.
    static func greenShade(for hex: UInt32) -> UInt32 {
        let r = Double((hex >> 16) & 0xFF), g = Double((hex >> 8) & 0xFF), b = Double(hex & 0xFF)
        switch 0.299 * r + 0.587 * g + 0.114 * b {
        case ..<70: return 0x306230
        case ..<120: return 0x4F7F2A
        case ..<185: return 0x8BAC0F
        default: return 0xC9DB5A
        }
    }
}

/// The three design fonts (all OFL, in Shared/Fonts). The raw value is the PostScript name.
enum EmberFont: String, CaseIterable {
    case pixel = "Silkscreen-Regular"
    case pixelBold = "Silkscreen-Bold"
    case display = "SofiaSansExtraCondensed-ExtraBold"
    case text = "InstrumentSans-Regular"
    case textMedium = "InstrumentSans-Medium"
    case textSemiBold = "InstrumentSans-SemiBold"

    private static let available = Set(allCases.filter { UIFont(name: $0.rawValue, size: 12) != nil })

    /// Scales with Dynamic Type relative to `style`; pass nil for a fixed size, as in artwork.
    /// Falls back to a matching system font if the file did not load.
    func font(size: CGFloat, relativeTo style: Font.TextStyle?) -> Font {
        if Self.available.contains(self) {
            guard let style else { return .custom(rawValue, fixedSize: size) }
            return .custom(rawValue, size: size, relativeTo: style)
        }
        let scaled = style.map { UIFontMetrics(forTextStyle: $0.uiStyle).scaledValue(for: size) } ?? size
        switch self {
        case .pixel: return .system(size: scaled, weight: .regular, design: .monospaced)
        case .pixelBold: return .system(size: scaled, weight: .bold, design: .monospaced)
        case .display: return .system(size: scaled, weight: .heavy).width(.compressed)
        case .text: return .system(size: scaled, weight: .regular)
        case .textMedium: return .system(size: scaled, weight: .medium)
        case .textSemiBold: return .system(size: scaled, weight: .semibold)
        }
    }
}

private extension Font.TextStyle {
    var uiStyle: UIFont.TextStyle {
        switch self {
        case .largeTitle: return .largeTitle
        case .title: return .title1
        case .title2: return .title2
        case .title3: return .title3
        case .headline: return .headline
        case .subheadline: return .subheadline
        case .callout: return .callout
        case .footnote: return .footnote
        case .caption: return .caption1
        case .caption2: return .caption2
        default: return .body
        }
    }
}

extension Font {
    /// Silkscreen: wordmark, eyebrows, stage names and labels. Never below 11pt.
    static func emberPixel(_ size: CGFloat, bold: Bool = false,
                           relativeTo style: Font.TextStyle? = .caption) -> Font {
        (bold ? EmberFont.pixelBold : .pixel).font(size: size, relativeTo: style)
    }

    /// Sofia Sans Extra Condensed ExtraBold: the big time and headlines.
    static func emberDisplay(_ size: CGFloat, relativeTo style: Font.TextStyle? = .largeTitle) -> Font {
        EmberFont.display.font(size: size, relativeTo: style)
    }

    /// Instrument Sans: reading text. Weights other than medium and semibold use regular.
    static func emberText(_ size: CGFloat, weight: Font.Weight = .regular,
                          relativeTo style: Font.TextStyle? = .body) -> Font {
        let font: EmberFont = weight == .semibold || weight == .bold ? .textSemiBold
            : weight == .medium ? .textMedium : .text
        return font.font(size: size, relativeTo: style)
    }

    static func pixelLabel(_ style: Font.TextStyle = .caption) -> Font {
        let size: CGFloat
        switch style {
        case .largeTitle, .title: size = 24
        case .title2: size = 20
        case .title3: size = 16
        case .headline, .body: size = 14
        case .callout, .subheadline: size = 12
        default: size = 11
        }
        return emberPixel(size, bold: true, relativeTo: style)
    }
}

/// Blocky target meter: a hardware-style row of cells, not a chart.
struct PixelMeter: View {
    let progress: Double
    var cells = 16

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<cells, id: \.self) { index in
                Rectangle().fill(Double(index) < progress * Double(cells) ? Theme.ember : Color.gray.opacity(0.3))
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Target progress"))
        .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
    }
}
