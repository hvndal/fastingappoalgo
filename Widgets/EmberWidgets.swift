import SwiftUI
import WidgetKit

@main
struct EmberWidgetBundle: WidgetBundle {
    var body: some Widget {
        EmberStatusWidget()
        EmberSwitchWidget()
        EmberLiveActivity()
        if #available(iOS 18.0, *) {
            EmberControl()
        }
    }
}

struct EmberEntry: TimelineEntry {
    let date: Date
    let snapshot: EmberSnapshot
    let unlocked: Bool

    var surface: EmberSurface { EmberSurface(snapshot) }
}

struct EmberProvider: TimelineProvider {
    private static let horizon: TimeInterval = 36 * 3600

    private func entries(at dates: [Date]) -> [EmberEntry] {
        let store = SharedStore.shared
        let start = store.startTime
        let heavy = store.lastMealHeavyCarbs
        let mode = store.selectedMode
        let settings = store.settings
        let religious = store.religious
        let since = store.religiousSince
        let endedAt = store.religiousEndedAt
        let unlocked = store.isUnlocked
        return dates.map { date in
            EmberEntry(date: date,
                       snapshot: .make(at: date, manualStart: start, heavyCarbs: heavy, mode: mode,
                                       settings: settings, religious: religious,
                                       religiousSince: since, religiousEndedAt: endedAt),
                       unlocked: unlocked)
        }
    }

    func placeholder(in context: Context) -> EmberEntry { entries(at: [.now])[0] }

    func getSnapshot(in context: Context, completion: @escaping (EmberEntry) -> Void) {
        completion(entries(at: [.now])[0])
    }

    /// One entry now, then one every half hour of each running or coming fast (the step the
    /// art changes in, which also covers every phase and the 24 hour mark), plus the
    /// boundaries and whole hours left of religious and custom windows.
    func getTimeline(in context: Context, completion: @escaping (Timeline<EmberEntry>) -> Void) {
        let now = Date.now
        let horizon = now.addingTimeInterval(Self.horizon)
        let snapshot = EmberSnapshot.current(at: now)
        var dates: Set<Date> = []
        var anchors = [snapshot.start, snapshot.manualStart].compactMap { $0 }

        if let mode = ReligiousMode(presetID: snapshot.preset.id) {
            let carry = ReligiousSchedule.carryHours * 3600
            let windows = ReligiousSchedule.windows(mode, settings: snapshot.religiousSettings,
                                                    endingAfter: now.addingTimeInterval(-carry), limit: 3)
            for window in windows {
                // A window can open while the app is closed.
                if window.start < horizon { anchors.append(window.start) }
                dates.formUnion([window.start.addingTimeInterval(-EmberSurface.upcomingLead),
                                 window.start, window.end, window.end.addingTimeInterval(carry)])
                for hours in 1...24 {
                    dates.insert(window.end.addingTimeInterval(-Double(hours) * 3600))
                    dates.insert(window.start.addingTimeInterval(-Double(min(hours, 12)) * 3600))
                }
                for minutes in [45, 30, 15] {
                    dates.insert(window.end.addingTimeInterval(-Double(minutes) * 60))
                    dates.insert(window.start.addingTimeInterval(-Double(minutes) * 60))
                }
            }
        }

        for anchor in Set(anchors) {
            var tick = max(0, (now.timeIntervalSince(anchor) / 1800).rounded(.up))
            while anchor.addingTimeInterval(tick * 1800) < horizon {
                dates.insert(anchor.addingTimeInterval(tick * 1800))
                tick += 1
            }
        }

        let upcoming = dates.filter { $0 > now && $0 < horizon }.sorted()
        completion(Timeline(entries: entries(at: [now] + upcoming),
                            policy: upcoming.isEmpty ? .after(now.addingTimeInterval(6 * 3600)) : .atEnd))
    }
}

/// Home Screen, StandBy and Lock Screen.
struct EmberStatusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "EmberStatus", provider: EmberProvider()) { entry in
            EmberStatusView(entry: entry)
        }
        .configurationDisplayName("Ember")
        .description("Your estimated phase at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular,
                            .accessoryRectangular, .accessoryInline])
        .contentMarginsDisabled()
    }
}

struct EmberStatusView: View {
    let entry: EmberEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if !entry.unlocked {
                LockedWidgetView()
            } else {
                let surface = entry.surface
                switch family {
                case .accessoryCircular: CircularView(surface: surface)
                case .accessoryInline: InlineView(surface: surface)
                case .accessoryRectangular: RectangularView(surface: surface)
                case .systemMedium: MediumView(surface: surface)
                default: SmallView(surface: surface)
                }
            }
        }
        .containerBackground(for: .widget) {
            if family == .systemSmall || family == .systemMedium { Theme.card }
        }
    }
}

extension View {
    /// How pixel art changes between two timeline entries or activity updates: the system's
    /// fade, or at once for a warning. Only opacity, so it is safe with Reduce Motion.
    func surfaceArtUpdate(_ rows: [String], atOnce: Bool) -> some View {
        let transition: AnyTransition = atOnce ? .identity : .opacity
        return id(rows).transition(transition)
    }

    /// The same for words.
    func surfaceTextUpdate(atOnce: Bool) -> some View {
        contentTransition(atOnce ? .identity : .opacity)
    }
}

/// The dark "screen" the pixel art sits on.
struct WidgetScreen<Content: View>: View {
    let green: Bool
    var estimate = false
    @ViewBuilder let content: Content

    @Environment(\.widgetRenderingMode) private var rendering

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(6)
            .background {
                // Tinted and clear Home Screens draw their own background.
                if rendering == .fullColor {
                    RoundedRectangle(cornerRadius: 12).fill(Theme.screen(green: green))
                }
            }
            .overlay(alignment: .topTrailing) {
                if estimate {
                    Text("EST.")
                        .font(.emberPixel(9, relativeTo: nil))
                        .foregroundStyle(rendering == .fullColor ? Theme.glassText : Color.primary)
                        .padding(6)
                }
            }
    }
}

/// Colour swatch and name, so a stage is never told by colour alone.
struct SurfaceEyebrow: View {
    let surface: EmberSurface

    var body: some View {
        HStack(spacing: 5) {
            Rectangle().fill(surface.tint.color).frame(width: 7, height: 7).widgetAccentable()
            Text(surface.eyebrow)
                .font(.emberPixel(11, bold: true, relativeTo: .caption2))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .surfaceTextUpdate(atOnce: surface.state == .warning)
        }
    }
}

private struct SmallView: View {
    let surface: EmberSurface

    var body: some View {
        VStack(spacing: 2) {
            WidgetScreen(green: surface.green, estimate: surface.state == .stage) {
                SurfaceArt(rows: surface.art, greenScreen: surface.green)
                    .surfaceArtUpdate(surface.art, atOnce: surface.state == .warning)
                    .widgetAccentable()
            }
            surface.liveValue
                .font(.emberDisplay(34, relativeTo: nil))
                .monospacedDigit()
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            SurfaceEyebrow(surface: surface)
            if surface.state == .warning {
                Text(surface.line)
                    .font(.emberText(11, relativeTo: nil))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
                    .surfaceTextUpdate(atOnce: true)
            } else if let confirm = surface.confirm {
                Text("Confirm locally. Ill, pregnant or nursing may be exempt.")
                    .font(.emberText(10, relativeTo: nil))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .accessibilityLabel(Text("\(confirm) \(EmberText.exemptions)"))
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(10)
        .accessibilityElement(children: .combine)
    }
}

private struct MediumView: View {
    let surface: EmberSurface

    var body: some View {
        HStack(spacing: 12) {
            WidgetScreen(green: surface.green, estimate: surface.state == .stage) {
                SurfaceArt(rows: surface.art, greenScreen: surface.green)
                    .surfaceArtUpdate(surface.art, atOnce: surface.state == .warning)
                    .widgetAccentable()
            }
            .aspectRatio(1, contentMode: .fit)
            VStack(alignment: .leading, spacing: 3) {
                SurfaceEyebrow(surface: surface)
                surface.liveValue
                    .font(.emberDisplay(36, relativeTo: nil))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(surface.line)
                    .font(.emberText(12, relativeTo: .caption))
                    .lineLimit(surface.confirm == nil ? 3 : 2)
                    .minimumScaleFactor(0.8)
                    .surfaceTextUpdate(atOnce: surface.state == .warning)
                if let meter = surface.meter {
                    SurfaceMeter(progress: meter, color: surface.tint.color).widgetAccentable()
                }
                if let confirm = surface.confirm {
                    Text("\(confirm) \(EmberText.exemptions)")
                        .font(.emberText(10, relativeTo: nil))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(4)
                        .minimumScaleFactor(0.8)
                } else {
                    Text(footnote)
                        .font(.emberText(11, relativeTo: .caption2))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(Theme.ink)
        .padding(12)
        .accessibilityElement(children: .combine)
    }

    private var footnote: String {
        switch surface.state {
        case .eating: return surface.note ?? EmberText.caption
        case .stage:
            return surface.note.map { String(localized: "\($0) · estimate") }
                ?? String(localized: "Estimate only")
        default: return surface.note ?? EmberText.caption
        }
    }
}

private struct RectangularView: View {
    let surface: EmberSurface

    var body: some View {
        HStack(spacing: 8) {
            SurfaceArt(rows: surface.art)
                .surfaceArtUpdate(surface.art, atOnce: surface.state == .warning)
                .frame(width: 40, height: 40)
                .widgetAccentable()
            VStack(alignment: .leading, spacing: 0) {
                Text(surface.eyebrow)
                    .font(.emberPixel(11, bold: true, relativeTo: nil))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .surfaceTextUpdate(atOnce: surface.state == .warning)
                surface.liveValue
                    .font(.headline.monospacedDigit())
                    .lineLimit(1)
                Text(detail)
                    .font(.caption2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .surfaceTextUpdate(atOnce: surface.state == .warning)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var detail: String {
        if surface.confirm != nil {
            // No room for the whole line: the time and "confirm locally".
            guard let date = surface.until else { return String(localized: "Confirm locally") }
            let clock = EmberSurface.clock(date, in: EmberSurface.timeZone(for: surface.snapshot))
            return String(localized: "\(clock) · confirm locally")
        }
        switch surface.state {
        case .warning: return String(localized: "Eat. Get medical advice.")
        case .stage: return surface.note ?? String(localized: "Estimate only")
        default: return surface.note ?? surface.line
        }
    }
}

private struct CircularView: View {
    let surface: EmberSurface

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            Gauge(value: surface.meter ?? 0) {
                EmptyView()
            } currentValueLabel: {
                VStack(spacing: 0) {
                    SurfaceArt(rows: surface.art)
                        .surfaceArtUpdate(surface.art, atOnce: surface.state == .warning)
                        .frame(width: 22, height: 22)
                        .widgetAccentable()
                    Text(label).font(.caption2.bold().monospacedDigit())
                }
            }
            .gaugeStyle(.accessoryCircularCapacity)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(surface.eyebrow), \(label)"))
    }

    /// Whole hours, or minutes in the last hour of a countdown.
    private var label: String {
        if let until = surface.until {
            let minutes = Int(EmberSurface.remaining(until, from: surface.snapshot.now) / 60)
            return minutes >= 60 ? String(localized: "\(minutes / 60)h") : String(localized: "\(minutes)m")
        }
        guard surface.snapshot.isFasting else { return String(localized: "Eat") }
        return String(localized: "\(Int(surface.snapshot.elapsedHours))h")
    }
}

private struct InlineView: View {
    let surface: EmberSurface

    var body: some View {
        Label {
            text
        } icon: {
            Image(systemName: symbol)
        }
    }

    private var text: Text {
        switch surface.state {
        case .eating:
            return Text("Not fasting")
        case .countdown:
            switch surface.mode {
            case .ramadan?: return Text("Iftar in \(surface.liveValue)")
            case .jewish?: return Text("Nightfall in \(surface.liveValue)")
            default: return Text("Window ends in \(surface.liveValue)")
            }
        case .upcoming:
            switch surface.mode {
            case .ramadan?: return Text("Suhoor ends in \(surface.liveValue)")
            case .jewish?: return Text("Fast begins in \(surface.liveValue)")
            default: return Text("Window starts in \(surface.liveValue)")
            }
        case .stage:
            return Text("\(surface.liveValue) · \(EmberSurface.sentenceCase(surface.eyebrow)) (est.)")
        case .warning:
            return Text("\(surface.liveValue) · Please eat")
        case .windowOver:
            return Text("Window ended · you can eat")
        case .dry:
            return Text("\(surface.liveValue) · Dry fast")
        case .info:
            return Text("\(surface.liveValue) since last meal")
        }
    }

    private var symbol: String {
        switch surface.state {
        case .eating: return "zzz"
        case .upcoming: return "sunrise"
        case .countdown, .dry: return "moon.stars"
        case .windowOver: return "fork.knife"
        case .warning: return "exclamationmark.triangle"
        case .stage, .info: return "flame"
        }
    }
}

/// Says what unlocks the widget. No pop-ups and no price: a tap opens the app.
struct LockedWidgetView: View {
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryInline:
            Label("Unlock in EmberState", systemImage: "lock.fill")
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 2) {
                    Image(systemName: "lock.fill")
                    Text("Unlock").font(.caption2)
                }
            }
        case .accessoryRectangular:
            HStack(spacing: 8) {
                Image(systemName: "lock.fill").font(.title2)
                VStack(alignment: .leading, spacing: 0) {
                    Text("LOCKED").font(.emberPixel(11, bold: true, relativeTo: nil))
                    Text("Unlock").font(.headline)
                    Text("Open EmberState").font(.caption2)
                }
                Spacer(minLength: 0)
            }
        case .systemMedium:
            HStack(spacing: 12) {
                WidgetScreen(green: false) {
                    SurfaceArt(rows: SurfaceArt.lock).padding(24)
                }
                .aspectRatio(1, contentMode: .fit)
                VStack(alignment: .leading, spacing: 6) {
                    Text("LOCKED").font(.emberPixel(11, bold: true, relativeTo: .caption2))
                    Text("Widgets come with the lifetime unlock.")
                        .font(.emberText(13, relativeTo: .footnote))
                    Text("Tap to open. The timer stays free.")
                        .font(.emberText(11, relativeTo: .caption2))
                        .foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundStyle(Theme.ink)
            .padding(12)
        default:
            VStack(spacing: 4) {
                WidgetScreen(green: false) {
                    SurfaceArt(rows: SurfaceArt.lock).padding(6)
                }
                Text("Widgets").font(.emberText(17, weight: .semibold, relativeTo: .headline))
                Text("Tap to unlock").font(.emberText(11, relativeTo: .caption2))
            }
            .foregroundStyle(Theme.ink)
            .padding(10)
        }
    }
}
