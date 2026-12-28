import AppIntents
import SwiftUI

/// The three looks of the wallpaper. Fixed colours, so the saved image never changes with
/// the appearance of the phone that shows it.
private struct WallpaperStyle {
    let background, card, ink, muted, accent: UInt32

    static let night = WallpaperStyle(background: 0x141211, card: 0x221F1D, ink: 0xF3EDE1,
                                      muted: 0xA99E92, accent: 0xE8742F)
    static let paper = WallpaperStyle(background: 0xF3EDE1, card: 0xFBF7EE, ink: 0x1F1C1A,
                                      muted: 0x6E6258, accent: 0x9C4410)
    static let pocket = WallpaperStyle(background: 0x14240F, card: 0x1F3A18, ink: 0xC9DB5A,
                                       muted: 0x8BAC0F, accent: 0xC9DB5A)
}

private struct WallpaperRow: Identifiable {
    let id: Int
    let time: String
    let detail: String
    let art: [String]
    let name: String
    let text: String
    var isHere = false
    var isAhead = false
}

/// A lock screen image listing when each phase begins, or the times of a religious or custom
/// window. The clock times are fixed at the start of a fast, so the picture stays correct
/// without ever updating. Nothing at 24 hours is shown before it has been reached.
struct WallpaperContent: View {
    let snapshot: EmberSnapshot
    var paper = false

    private var green: Bool { snapshot.settings.greenScreen }
    private var style: WallpaperStyle { green ? .pocket : paper ? .paper : .night }
    private var mode: ReligiousMode? { ReligiousMode(presetID: snapshot.preset.id) }
    private var zone: TimeZone { EmberSurface.timeZone(for: snapshot) }

    var body: some View {
        ZStack(alignment: .top) {
            dots
            VStack(alignment: .leading, spacing: 0) {
                // The top third stays clear for the lock screen clock.
                Spacer().frame(height: 274)
                Text(headline)
                    .font(.emberDisplay(36, relativeTo: nil))
                    .foregroundStyle(Color(hex: style.accent))
                Text(subheadline.localizedUppercase)
                    .font(.emberPixel(11, relativeTo: nil))
                    .padding(.bottom, 16)
                VStack(spacing: 6) {
                    ForEach(rows) { row in
                        rowView(row)
                    }
                }
                if let message {
                    Text(message)
                        .font(.emberText(15, relativeTo: nil))
                        .padding(.top, 8)
                }
                Text(footer)
                    .font(.emberText(11, relativeTo: nil))
                    .foregroundStyle(Color(hex: style.muted))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 16)
                // The bottom stays clear for the torch and camera buttons.
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 22)
        }
        .foregroundStyle(Color(hex: style.ink))
        .frame(width: 393, height: 852, alignment: .top)
        .background(Color(hex: style.background))
        .clipped()
    }

    private var dots: some View {
        Canvas { context, size in
            let cell: CGFloat = 7
            let depth = 130 / cell
            for y in 0..<Int(depth) {
                let fade = 1 - Double(y) / Double(depth)
                for x in 0..<Int(size.width / cell) + 1 where Morph.threshold(x: x, y: y) < fade * fade * 0.55 {
                    let rect = CGRect(x: CGFloat(x) * cell, y: CGFloat(y) * cell, width: 3, height: 3)
                    context.fill(Path(rect), with: .color(Color(hex: style.accent)))
                }
            }
        }
        .frame(width: 393, height: 130)
    }

    private func rowView(_ row: WallpaperRow) -> some View {
        HStack(spacing: 10) {
            Text(verbatim: "\(row.id)")
                .font(.emberPixel(11, bold: true, relativeTo: nil))
                .foregroundStyle(Color(hex: row.isHere ? style.background : style.ink))
                .frame(width: 20, height: 20)
                .background(Circle().fill(Color(hex: row.isHere ? style.accent : style.background)))
                .overlay(Circle().stroke(Color(hex: row.isHere ? style.accent : style.ink), lineWidth: 1.5))
            VStack(alignment: .leading, spacing: 0) {
                Text(row.time).font(.emberDisplay(27, relativeTo: nil))
                Text(row.detail)
                    .font(.emberText(11, relativeTo: nil))
                    .foregroundStyle(Color(hex: style.muted))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: 88, alignment: .leading)
            PixelGrid(rows: row.art, greenScreen: green)
                .frame(width: 40, height: 40)
                .opacity(row.isAhead ? 0.5 : 1)
            VStack(alignment: .leading, spacing: 1) {
                Text(row.name).font(.emberPixel(11, bold: true, relativeTo: nil))
                Text(row.text).font(.emberText(11, relativeTo: nil))
                if row.isHere {
                    Text("YOU ARE HERE")
                        .font(.emberPixel(11, relativeTo: nil))
                        .foregroundStyle(Color(hex: style.accent))
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .frame(height: 68)
        .background {
            if row.isHere {
                RoundedRectangle(cornerRadius: 12).fill(Color(hex: style.card))
                RoundedRectangle(cornerRadius: 12).stroke(Color(hex: style.accent), lineWidth: 1.5)
            }
        }
    }

    // MARK: Content

    /// The window shown in a dry mode: the one running now, otherwise the next.
    private var window: FastWindow? { snapshot.religious?.current ?? snapshot.religious?.next }

    private var headline: String {
        if snapshot.isDry {
            guard let window else { return String(localized: "YOUR FAST") }
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = zone
            return window.contains(snapshot.now) || calendar.isDate(window.start, inSameDayAs: snapshot.now)
                ? String(localized: "TODAY'S FAST") : String(localized: "NEXT FAST")
        }
        if green { return String(localized: "EMBER POCKET") }
        if snapshot.heavyCarbs && snapshot.isFasting { return String(localized: "A SLOWER START") }
        return String(localized: "YOUR TIMELINE")
    }

    private var subheadline: String {
        if snapshot.isDry {
            guard let window else { return snapshot.preset.name }
            var day = Date.FormatStyle.dateTime.weekday(.wide).day().month()
            day.timeZone = zone
            let date = window.start.formatted(day)
            guard let place = snapshot.religiousSettings.place?.name else { return date }
            return "\(place) · \(date)"
        }
        let clock = EmberSurface.clock(snapshot.start ?? snapshot.now, in: zone)
        if !snapshot.isFasting { return String(localized: "If you stop eating at \(clock)") }
        return snapshot.heavyCarbs ? String(localized: "Carb-heavy meal \(clock)")
            : String(localized: "Last meal \(clock)")
    }

    private var rows: [WallpaperRow] {
        if snapshot.preset.isInfoOnly { return [] }
        return snapshot.isDry ? windowRows : phaseRows
    }

    private var phaseRows: [WallpaperRow] {
        let start = snapshot.start ?? snapshot.now
        let heavy = snapshot.heavyCarbs
        let fasting = snapshot.isFasting
        var calendar = Calendar.current
        calendar.timeZone = zone
        return FastingPhase.allCases
            // The 24 hour row appears only once it has been reached.
            .filter { $0 < .deep || snapshot.elapsedHours >= PhaseEngine.startHour(of: $0, heavyCarbs: heavy) }
            .map { phase in
                let date = PhaseEngine.date(of: phase, start: start, heavyCarbs: heavy)
                let hours = Int(PhaseEngine.startHour(of: phase, heavyCarbs: heavy))
                let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: start),
                                                   to: calendar.startOfDay(for: date)).day ?? 0
                let detail: String
                switch days {
                case 0: detail = String(localized: "\(hours) h")
                case 1: detail = String(localized: "\(hours) h · next day")
                default: detail = String(localized: "\(hours) h · day \(days + 1)")
                }
                return WallpaperRow(id: phase.rawValue + 1, time: EmberSurface.clock(date, in: zone),
                                    detail: detail, art: SpriteKind(phase).frames[0],
                                    name: phase.title, text: phase.subtitle,
                                    isHere: fasting && snapshot.phase == phase,
                                    isAhead: fasting && date > snapshot.now)
            }
    }

    private var windowRows: [WallpaperRow] {
        guard let window else { return [] }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone

        func art(at date: Date) -> [String] {
            calendar.component(.hour, from: date) < 14 ? SpriteData.sunrise[0] : SpriteData.sunset[0]
        }

        var moments: [(date: Date, art: [String], name: String, text: String)] = []
        let startName: String, startText: String, endName: String, endText: String
        var endArt = art(at: window.end)
        switch mode {
        case .ramadan?:
            startName = String(localized: "DAWN")
            startText = String(localized: "Suhoor ends, fast begins")
            endName = String(localized: "SUNSET")
            endText = String(localized: "Iftar, fast ends")
        case .jewish?:
            startName = String(localized: "START")
            startText = String(localized: "Fast begins")
            endName = String(localized: "NIGHTFALL")
            endText = String(localized: "Fast ends")
            endArt = SpriteData.nightStars[0]
        case .custom?, nil:
            startName = String(localized: "START")
            startText = String(localized: "Window starts")
            endName = String(localized: "END")
            endText = String(localized: "Window ends")
        }
        moments.append((window.start, art(at: window.start), startName, startText))
        if let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: window.start),
           noon > window.start, noon < window.end {
            moments.append((noon, SpriteData.sunrise[0], String(localized: "MIDDAY"),
                            String(localized: "Fast in progress")))
        }
        moments.append((window.end, endArt, endName, endText))

        let here = window.contains(snapshot.now) ? moments.lastIndex(where: { $0.date <= snapshot.now }) : nil
        return moments.enumerated().map { index, moment in
            var day = Date.FormatStyle.dateTime.weekday(.abbreviated)
            day.timeZone = zone
            return WallpaperRow(id: index + 1, time: EmberSurface.clock(moment.date, in: zone),
                                detail: moment.date.formatted(day), art: moment.art,
                                name: moment.name, text: moment.text, isHere: index == here)
        }
    }

    /// Said instead of rows when there are no times to list.
    private var message: String? {
        if snapshot.preset.isInfoOnly {
            return String(localized: "This style includes food, so the phase times do not apply.")
        }
        guard snapshot.isDry && window == nil else { return nil }
        if mode != nil && snapshot.religiousSettings.place == nil {
            return String(localized: "Pick your city in EmberState to see the times.")
        }
        return String(localized: "Times vary. Confirm with your mosque, rabbi or community.")
    }

    private var footer: String {
        var lines: [String] = []
        if let warning = snapshot.warning {
            lines.append(warning)
        } else if snapshot.isFasting && EndGuard.requiresConfirmation(elapsedHours: snapshot.elapsedHours) {
            lines.append(EmberText.longFastWarning)
        }
        if snapshot.isDry {
            if window != nil { lines.append(EmberSurface.confirmLine(mode)) }
            lines.append(EmberText.exemptions)
        }
        lines.append(snapshot.isDry ? String(localized: "Not medical advice.")
                     : String(localized: "Estimated windows. Not medical advice."))
        return lines.joined(separator: "\n")
    }

    @MainActor
    static func png(for snapshot: EmberSnapshot, paper: Bool = false) -> Data? {
        let renderer = ImageRenderer(content: WallpaperContent(snapshot: snapshot, paper: paper))
        renderer.scale = 3
        return renderer.uiImage?.pngData()
    }
}

struct WallpaperView: View {
    @EnvironmentObject private var model: EmberModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var image: UIImage?

    var body: some View {
        Form {
            if let image {
                Section {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 420)
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel(Text("Wallpaper preview"))
                        .screenFadeIn()
                    ShareLink("Save or share", item: Image(uiImage: image),
                              preview: SharePreview("Timeline wallpaper", image: Image(uiImage: image)))
                }
            }
            Section("Set it automatically") {
                Text("1. Open Shortcuts and make a new shortcut.")
                Text("2. Add \"Get Timeline Wallpaper\" from this app.")
                Text("3. Add \"Set Wallpaper Photo\" and choose Lock Screen.")
                Text("4. Run it after you start a fast.")
            }
            if !model.snapshot(at: .now).isFasting {
                Text("Start a fast to see real times. This preview uses the current time.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.paper.ignoresSafeArea())
        .navigationTitle("Timeline wallpaper")
        .task(id: colorScheme) {
            image = WallpaperContent.png(for: model.snapshot(at: .now), paper: colorScheme == .light)
                .flatMap(UIImage.init(data:))
        }
    }
}

struct TimelineWallpaperIntent: AppIntent {
    static var title: LocalizedStringResource = "Get Timeline Wallpaper"
    static var description = IntentDescription("A lock screen image showing when each phase begins.")

    @Parameter(title: "Paper style", default: false)
    var paper: Bool

    enum Failure: Error, CustomLocalizedStringResourceConvertible {
        case locked, render

        var localizedStringResource: LocalizedStringResource {
            switch self {
            case .locked: return "Unlock Lifetime in the app to use this."
            case .render: return "The wallpaper could not be drawn."
            }
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        guard SharedStore.shared.isUnlocked else { throw Failure.locked }
        guard let data = WallpaperContent.png(for: .current(), paper: paper) else { throw Failure.render }
        return .result(value: IntentFile(data: data, filename: "ember-timeline.png", type: .png))
    }
}
