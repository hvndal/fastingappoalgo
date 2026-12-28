import SwiftUI

// MARK: - Screen

/// A page with the back key and title on top, buttons near the bottom, and the two notes every
/// religious screen carries. Timer screens add the medical caption.
struct ReligiousScreen<Content: View, Bottom: View>: View {
    private let title: String
    private let spacing: CGFloat
    private let caption: Bool
    private let content: Content
    private let bottom: Bottom

    @Environment(\.dismiss) private var dismiss

    init(title: String, spacing: CGFloat = 8, caption: Bool = false,
         @ViewBuilder content: () -> Content, @ViewBuilder bottom: () -> Bottom) {
        self.title = title
        self.spacing = spacing
        self.caption = caption
        self.content = content()
        self.bottom = bottom()
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: spacing) {
                        content
                        Spacer(minLength: 12)
                        bottom
                        VStack(spacing: 2) {
                            if caption { note(EmberText.caption) }
                            note(EmberText.confirmTimes)
                            note(EmberText.exemptions)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 8)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.paper.ignoresSafeArea())
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button { dismiss() } label: {
                ReligiousGlyph(rows: ReligiousGlyph.back, color: Theme.ink)
                    .frame(width: 12, height: 18)
                    .frame(width: 44, height: 44)
                    .religiousCard(radius: 12)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Back"))
            Text(title)
                .font(.emberDisplay(30, relativeTo: .title))
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: 560, minHeight: 56)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.emberText(12, relativeTo: .caption))
            .foregroundStyle(Theme.muted)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
            .fixedSize(horizontal: false, vertical: true)
    }
}

extension ReligiousScreen where Bottom == EmptyView {
    init(title: String, spacing: CGFloat = 8, caption: Bool = false, @ViewBuilder content: () -> Content) {
        self.init(title: title, spacing: spacing, caption: caption, content: content, bottom: { EmptyView() })
    }
}

// MARK: - Text

struct ReligiousHeadline: View {
    private let text: String
    private let size: CGFloat
    private let alignment: Alignment

    init(_ text: String, size: CGFloat = 30, alignment: Alignment = .leading) {
        self.text = text
        self.size = size
        self.alignment = alignment
    }

    var body: some View {
        Text(text)
            .font(.emberDisplay(size, relativeTo: .title))
            .multilineTextAlignment(alignment == .center ? .center : .leading)
            .frame(maxWidth: .infinity, alignment: alignment)
            .accessibilityAddTraits(.isHeader)
    }
}

struct ReligiousNote: View {
    private let text: String
    private let centered: Bool

    init(_ text: String, centered: Bool = false) {
        self.text = text
        self.centered = centered
    }

    var body: some View {
        Text(text)
            .font(.emberText(14, relativeTo: .callout))
            .foregroundStyle(Theme.muted)
            .multilineTextAlignment(centered ? .center : .leading)
            .frame(maxWidth: .infinity, alignment: centered ? .center : .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// The small pixel capitals above a group.
struct ReligiousLabel: View {
    private let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.emberPixel(12, relativeTo: .caption))
            .tracking(0.5)
            .foregroundStyle(Theme.muted)
    }
}

struct ReligiousLinkLabel: View {
    private let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.emberText(16, weight: .semibold, relativeTo: .body))
            .underline()
            .foregroundStyle(Theme.emberText)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
    }
}

// MARK: - Cards and rows

extension View {
    func religiousCard(radius: CGFloat = 12, border: Color = Theme.line, width: CGFloat = 1) -> some View {
        background(Theme.card, in: RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(border, lineWidth: width))
    }
}

/// A titled note. `isWarning` gives it the red edge used for health advice.
struct ReligiousCard<Content: View>: View {
    private let title: String
    private let icon: [[String]]?
    private let isWarning: Bool
    private let content: Content

    init(title: String, icon: [[String]]? = nil, isWarning: Bool = false,
         @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.isWarning = isWarning
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                if let icon { ReligiousIconTile(frames: icon, size: 44) }
                Text(title)
                    .font(.emberText(18, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(isWarning ? Theme.danger : Theme.ink)
                    .accessibilityAddTraits(.isHeader)
            }
            content
                .font(.emberText(16, relativeTo: .body))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .religiousCard(border: isWarning ? Theme.danger : Theme.line, width: isWarning ? 2 : 1)
    }
}

extension ReligiousCard where Content == Text {
    init(title: String, icon: [[String]]? = nil, isWarning: Bool = false, text: String) {
        self.init(title: title, icon: icon, isWarning: isWarning) { Text(text) }
    }
}

struct ReligiousRow: View {
    enum Trailing { case plain, chevron }

    let title: String
    var subtitle: String?
    var icon: [[String]]?
    var trailing = Trailing.plain
    var isSelected = false

    var body: some View {
        HStack(spacing: 12) {
            if let icon { ReligiousIconTile(frames: icon, size: 36) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.emberText(16, weight: .semibold, relativeTo: .body))
                if let subtitle {
                    Text(subtitle)
                        .font(.emberText(14, relativeTo: .callout))
                        .foregroundStyle(Theme.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if isSelected && trailing == .plain {
                ReligiousGlyph(rows: ReligiousGlyph.check, color: Theme.emberText)
                    .frame(width: 18, height: 14)
            }
            if trailing == .chevron {
                ReligiousGlyph(rows: ReligiousGlyph.forward, color: Theme.muted)
                    .frame(width: 8, height: 12)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 56)
        .religiousCard(border: isSelected ? Theme.ember : Theme.line, width: isSelected ? 2 : 1)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct ReligiousToggleRow: View {
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.emberText(16, weight: .semibold, relativeTo: .body))
                Text(subtitle)
                    .font(.emberText(14, relativeTo: .callout))
                    .foregroundStyle(Theme.muted)
            }
        }
        .tint(.green)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 56)
        .religiousCard()
    }
}

/// A numbered point, as on the location and "about these times" screens.
struct ReligiousNumberedRow: View {
    let number: Int
    let text: String
    var fill = Theme.ember
    var numberColor = Theme.onEmber
    var strong = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(verbatim: "\(number)")
                .font(.emberPixel(11, bold: true, relativeTo: .caption))
                .foregroundStyle(numberColor)
                .frame(width: 26, height: 26)
                .background(fill, in: RoundedRectangle(cornerRadius: 9))
                .accessibilityHidden(true)
            Text(text)
                .font(.emberText(16, weight: strong ? .semibold : .regular, relativeTo: .body))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Buttons

/// The full width keys: ember for the main action, card colour for the rest.
struct ReligiousButton: View {
    let title: String
    var isPrimary = true
    let action: () -> Void

    var body: some View {
        Button(action: action) { ReligiousButtonLabel(title: title, isPrimary: isPrimary) }
            .buttonStyle(ReligiousPressStyle())
    }
}

struct ReligiousButtonLabel: View {
    private let title: String
    private let isPrimary: Bool

    @Environment(\.isEnabled) private var isEnabled

    init(title: String, isPrimary: Bool = true) {
        self.title = title
        self.isPrimary = isPrimary
    }

    var body: some View {
        Text(title)
            .font(.emberPixel(16, bold: true, relativeTo: .headline))
            .multilineTextAlignment(.center)
            .foregroundStyle(isPrimary ? Theme.onEmber : Theme.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(isPrimary ? Theme.ember : Theme.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(isPrimary ? Theme.onEmber : Theme.ink, lineWidth: 2))
            .background(RoundedRectangle(cornerRadius: 12)
                .fill(Theme.onEmber)
                .offset(y: isPrimary ? 4 : 0))
            .padding(.bottom, isPrimary ? 4 : 0)
            .opacity(isEnabled ? 1 : 0.5)
            .contentShape(Rectangle())
    }
}

struct ReligiousPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.offset(y: configuration.isPressed ? 2 : 0)
    }
}

/// A row of choices, one of them picked.
struct ReligiousChoices<Value: Hashable>: View {
    let options: [(value: Value, title: String)]
    let selected: Value
    let select: (Value) -> Void

    var body: some View {
        HStack(spacing: 8) {
            ForEach(options, id: \.value) { option in
                let isOn = option.value == selected
                Button { select(option.value) } label: {
                    Text(option.title)
                        .font(.emberText(16, weight: .semibold, relativeTo: .body))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(isOn ? Theme.onEmber : Theme.ink)
                        .padding(.horizontal, 4)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(isOn ? Theme.ember : Theme.card, in: RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(isOn ? Theme.ember : Theme.line, lineWidth: 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }
}

// MARK: - Pixel art

/// Small pixel marks in one colour.
struct ReligiousGlyph: View {
    static let back = ["..##", ".##.", "##..", ".##.", "..##"]
    static let forward = ["##..", ".##.", "..##", ".##.", "##.."]
    static let check = ["......#", ".....##", "#...##.", "##.##..", ".###...", "..#...."]
    static let search = [".###...", "#...#..", "#...#..", "#...#..", ".###...", "....#..", ".....#."]

    let rows: [String]
    let color: Color

    var body: some View {
        Canvas { context, size in
            let cells = rows.map(Array.init)
            guard let columns = cells.first?.count else { return }
            let side = min(size.width / CGFloat(columns), size.height / CGFloat(cells.count))
            let origin = CGPoint(x: (size.width - side * CGFloat(columns)) / 2,
                                 y: (size.height - side * CGFloat(cells.count)) / 2)
            var path = Path()
            for (y, row) in cells.enumerated() {
                for (x, key) in row.enumerated() where key == "#" {
                    path.addRect(CGRect(x: origin.x + CGFloat(x) * side, y: origin.y + CGFloat(y) * side,
                                        width: side, height: side))
                }
            }
            context.fill(path, with: .color(color), style: FillStyle(antialiased: false))
        }
        .accessibilityHidden(true)
    }
}

/// A 24x24 sprite that flickers between its frames unless motion is reduced.
struct ReligiousSprite: View {
    private let frames: [[String]]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isLuminanceReduced) private var dimmed

    init(frames: [[String]]) { self.frames = frames }

    var body: some View {
        if frames.count > 1 && !reduceMotion && !dimmed {
            TimelineView(.periodic(from: .now, by: 0.45)) { timeline in
                PixelGrid(rows: frames[Int(timeline.date.timeIntervalSinceReferenceDate / 0.45) % frames.count])
            }
        } else {
            PixelGrid(rows: frames.first ?? [], outline: dimmed)
        }
    }
}

/// A sprite on a small dark screen.
struct ReligiousIconTile: View {
    let frames: [[String]]
    let size: CGFloat

    var body: some View {
        PixelGrid(rows: frames.first ?? [])
            .frame(width: size, height: size)
            .background(Theme.glass, in: RoundedRectangle(cornerRadius: size > 48 ? 12 : 6))
            .accessibilityHidden(true)
    }
}

/// The large framed pixel window.
struct ReligiousPixelWindow: View {
    let frames: [[String]]

    var body: some View {
        ReligiousSprite(frames: frames)
            .frame(width: 144, height: 144)
            .frame(maxWidth: .infinity, minHeight: 168)
            .background(Theme.glass, in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24)
                .strokeBorder(Color(light: 0xD6CBB8, dark: 0x332E2B), lineWidth: 8))
            .accessibilityHidden(true)
    }
}

/// The dithered sky with the sun or moon on its dotted arc. Decorative: the times are in text.
struct ReligiousSunTrack: View {
    enum Sky {
        case dawn, morning, day, golden, sunset, night

        var rows: [String] {
            switch self {
            case .dawn: return SunTrackArt.dawn
            case .morning: return SunTrackArt.morning
            case .day: return SunTrackArt.day
            case .golden: return SunTrackArt.golden
            case .sunset: return SunTrackArt.sunset
            case .night: return SunTrackArt.night
            }
        }

        /// Which picture fits the sun at the chosen place, or a 6 to 18 day without one.
        static func at(_ date: Date, place: Place?) -> Sky {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = place?.timeZone ?? .current
            func sun(_ edge: Solar.Edge) -> Date? {
                place.flatMap {
                    Solar.time(on: date, at: $0.coordinate, zenith: Solar.horizonZenith, edge: edge, calendar: calendar)
                }
            }
            let rise = sun(.rising) ?? calendar.date(bySettingHour: 6, minute: 0, second: 0, of: date) ?? date
            let set = sun(.setting) ?? calendar.date(bySettingHour: 18, minute: 0, second: 0, of: date) ?? date
            if date < rise.addingTimeInterval(-90 * 60) || date >= set.addingTimeInterval(45 * 60) { return .night }
            if date < rise.addingTimeInterval(45 * 60) { return .dawn }
            if date >= set.addingTimeInterval(-30 * 60) { return .sunset }
            if date >= set.addingTimeInterval(-150 * 60) { return .golden }
            return date < rise.addingTimeInterval(set.timeIntervalSince(rise) * 0.35) ? .morning : .day
        }
    }

    let sky: Sky

    var body: some View {
        GeometryReader { proxy in
            Canvas { context, size in
                let rows = sky.rows.map(Array.init)
                guard let columns = rows.first?.count else { return }
                let width = size.width / CGFloat(columns)
                let height = size.height / CGFloat(rows.count)
                var paths: [Character: Path] = [:]
                for (y, row) in rows.enumerated() {
                    // Edges are rounded to whole points so that no seams show between cells.
                    let top = (CGFloat(y) * height).rounded()
                    let bottom = (CGFloat(y + 1) * height).rounded()
                    var x = 0
                    while x < row.count {
                        var end = x + 1
                        while end < row.count && row[end] == row[x] { end += 1 }
                        let left = (CGFloat(x) * width).rounded()
                        let right = (CGFloat(end) * width).rounded()
                        paths[row[x], default: Path()].addRect(
                            CGRect(x: left, y: top, width: right - left, height: bottom - top))
                        x = end
                    }
                }
                for (key, path) in paths {
                    context.fill(path, with: .color(Color(hex: SpriteData.palette[key] ?? 0xFFFFFF)),
                                 style: FillStyle(antialiased: false))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: proxy.size.width * 16 / 360))
        }
        .aspectRatio(360.0 / 168.0, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

// MARK: - I ATE / NOT EATING

/// The two hardware keys. The one for the current state is pressed in and lit.
struct ReligiousKeys: View {
    let isFasting: Bool
    /// Ending is a long fast: the key says that it asks first.
    let asksFirst: Bool
    let ate: () -> Void
    let notEating: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            key(title: String(localized: "I ATE"), spoken: String(localized: "I ate"), isCurrent: !isFasting,
                action: ate,
                hint: asksFirst ? String(localized: "Asks you to confirm") : String(localized: "Stops the timer"),
                otherState: asksFirst ? String(localized: "ASKS FIRST") : String(localized: "TAP"))
            key(title: String(localized: "NOT EATING"), spoken: String(localized: "Not eating"), isCurrent: isFasting,
                action: notEating, hint: String(localized: "Starts the timer"),
                otherState: String(localized: "TAP"))
        }
    }

    private func key(title: String, spoken: String, isCurrent: Bool, action: @escaping () -> Void,
                     hint: String, otherState: String) -> some View {
        Button {
            if !isCurrent { action() }
        } label: {
            EmptyView()
        }
        .buttonStyle(ReligiousKeyStyle(title: title, state: isCurrent ? String(localized: "NOW") : otherState,
                                       isCurrent: isCurrent))
        .accessibilityLabel(Text(spoken))
        .accessibilityHint(Text(isCurrent ? "" : hint))
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}

private struct ReligiousKeyStyle: ButtonStyle {
    let title: String
    let state: String
    let isCurrent: Bool

    func makeBody(configuration: Configuration) -> some View {
        let text = isCurrent ? Theme.onEmber : Color(hex: 0xF3EDE1)
        let down: CGFloat = isCurrent || configuration.isPressed ? 4 : 0
        return VStack(spacing: 8) {
            HStack(spacing: 6) {
                Rectangle()
                    .fill(isCurrent ? text : .clear)
                    .overlay(Rectangle().strokeBorder(text, lineWidth: 1.5))
                    .frame(width: 8, height: 8)
                Text(state).font(.emberPixel(11, relativeTo: .caption))
            }
            Text(title).font(.emberPixel(16, bold: true, relativeTo: .headline))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .foregroundStyle(text)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, minHeight: 88)
        .background(isCurrent ? Theme.ember : Color(light: 0x3D3632, dark: 0x423A35),
                    in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(text, lineWidth: 2))
        .offset(y: down)
        .background(RoundedRectangle(cornerRadius: 20).fill(Theme.onEmber).offset(y: 6))
        .padding(.bottom, 6)
        .contentShape(Rectangle())
    }
}
