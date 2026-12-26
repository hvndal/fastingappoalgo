import SwiftUI
import UIKit

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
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

extension Font {
    static func pixelLabel(_ style: Font.TextStyle = .caption) -> Font {
        .system(style, design: .monospaced).weight(.bold)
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
