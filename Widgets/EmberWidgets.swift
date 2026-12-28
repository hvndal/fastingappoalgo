import SwiftUI
import WidgetKit

@main
struct EmberWidgetBundle: WidgetBundle {
    var body: some Widget {
        EmberStatusWidget()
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
}

struct EmberProvider: TimelineProvider {
    private func entry(at date: Date) -> EmberEntry {
        EmberEntry(date: date, snapshot: .current(at: date), unlocked: SharedStore.shared.isUnlocked)
    }

    func placeholder(in context: Context) -> EmberEntry { entry(at: .now) }

    func getSnapshot(in context: Context, completion: @escaping (EmberEntry) -> Void) {
        completion(entry(at: .now))
    }

    /// One entry now, then every 30 minutes, at every phase change and at every religious or
    /// custom window boundary for two days.
    func getTimeline(in context: Context, completion: @escaping (Timeline<EmberEntry>) -> Void) {
        let now = Date.now
        let horizon = now.addingTimeInterval(48 * 3600)
        let snapshot = EmberSnapshot.current(at: now)
        var boundaries: [Date] = []
        if let mode = ReligiousMode(presetID: snapshot.preset.id) {
            let carry = ReligiousSchedule.carryHours * 3600
            boundaries = ReligiousSchedule.windows(mode, settings: snapshot.religiousSettings,
                                                   endingAfter: now.addingTimeInterval(-carry), limit: 4)
                .flatMap { [$0.start, $0.end, $0.end.addingTimeInterval(carry)] }
        }
        var dates: Set<Date> = [now]
        // A window can open while the app is closed, so a mode with windows keeps ticking.
        if snapshot.isFasting || !boundaries.isEmpty {
            dates.formUnion((1...96).map { now.addingTimeInterval(Double($0) * 1800) })
        }
        if let start = snapshot.start {
            boundaries += FastingPhase.allCases
                .map { PhaseEngine.date(of: $0, start: start, heavyCarbs: snapshot.heavyCarbs) }
        }
        dates.formUnion(boundaries.filter { $0 > now && $0 < horizon })
        completion(Timeline(entries: dates.sorted().map(entry(at:)), policy: .atEnd))
    }
}

/// Home Screen, StandBy desk clock and Lock Screen.
struct EmberStatusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "EmberStatus", provider: EmberProvider()) { entry in
            EmberStatusView(entry: entry)
        }
        .configurationDisplayName("Ember")
        .description("Your estimated phase at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular,
                            .accessoryRectangular, .accessoryInline])
    }
}

struct EmberStatusView: View {
    let entry: EmberEntry
    @Environment(\.widgetFamily) private var family

    private var snapshot: EmberSnapshot { entry.snapshot }
    private var green: Bool { snapshot.settings.greenScreen }
    private var kind: SpriteKind { snapshot.isDryFasting ? .crescentLantern : SpriteKind(snapshot.phase) }

    var body: some View {
        Group {
            if !entry.unlocked {
                locked
            } else {
                switch family {
                case .accessoryCircular:
                    PixelSpriteView(kind: kind).padding(4)
                case .accessoryInline:
                    Text(snapshot.title)
                case .accessoryRectangular:
                    HStack(spacing: 8) {
                        PixelSpriteView(kind: kind).frame(width: 40, height: 40)
                        VStack(alignment: .leading) {
                            Text(snapshot.title).font(.pixelLabel(.headline))
                            timer
                        }
                    }
                case .systemMedium:
                    HStack(spacing: 16) {
                        sprite
                        VStack(alignment: .leading, spacing: 4) {
                            Text(snapshot.title).font(.pixelLabel(.title3))
                            timer.font(.title.monospacedDigit())
                            Text(snapshot.subtitle).font(.caption)
                            Text("Estimate only").font(.caption2).opacity(0.6)
                        }
                    }
                    .foregroundStyle(Theme.glassText)
                default:
                    VStack(spacing: 4) {
                        sprite
                        Text(snapshot.title).font(.pixelLabel(.footnote))
                        timer.font(.title3.monospacedDigit())
                    }
                    .foregroundStyle(Theme.glassText)
                }
            }
        }
        .containerBackground(for: .widget) { Theme.screen(green: green) }
    }

    private var sprite: some View { PixelSpriteView(kind: kind, greenScreen: green) }

    @ViewBuilder private var timer: some View {
        if let start = snapshot.start {
            Text(start, style: .timer).multilineTextAlignment(family == .systemSmall ? .center : .leading)
        }
    }

    @ViewBuilder private var locked: some View {
        if family == .accessoryInline {
            Text("Unlock in app")
        } else {
            VStack(spacing: 4) {
                Image(systemName: "lock.fill")
                Text("Unlock in app").font(.caption2)
            }
            .foregroundStyle(family == .systemSmall || family == .systemMedium ? Theme.glassText : Color.primary)
        }
    }
}
