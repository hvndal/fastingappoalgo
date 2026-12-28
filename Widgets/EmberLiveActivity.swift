import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

private typealias EmberContext = ActivityViewContext<EmberActivityAttributes>

struct EmberLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: EmberActivityAttributes.self) { context in
            ActivityContentView(context: context)
                .activityBackgroundTint(Theme.card)
                .activitySystemActionForegroundColor(Theme.ink)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        ActivityArt(context: context).frame(width: 44, height: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(context.eyebrow).font(.emberPixel(11, bold: true, relativeTo: .caption2))
                                .surfaceTextUpdate(atOnce: context.isWarning)
                            Text(context.line)
                                .font(.emberText(12, relativeTo: .caption))
                                .lineLimit(2)
                                .surfaceTextUpdate(atOnce: context.isWarning)
                        }
                    }
                    .dynamicIsland(verticalPlacement: .belowIfTooWide)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    ActivityClock(context: context)
                        .font(.emberDisplay(30, relativeTo: nil))
                        .foregroundStyle(context.tint.onBlack)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 110, alignment: .trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        ActivityMeter(context: context, color: context.tint.onBlack)
                        HStack(alignment: .center, spacing: 8) {
                            Text(footnote(context))
                                .font(.emberText(11, relativeTo: .caption2))
                                .foregroundStyle(.secondary)
                                .lineLimit(3)
                                .minimumScaleFactor(0.8)
                            Spacer(minLength: 0)
                            ActivityEndButton(context: context)
                        }
                    }
                }
            } compactLeading: {
                ActivityArt(context: context).frame(width: 22, height: 22)
            } compactTrailing: {
                Group {
                    if context.isStale {
                        Text("open")
                    } else {
                        ActivityClock(context: context)
                            .foregroundStyle(context.tint.onBlack)
                    }
                }
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 56, alignment: .trailing)
            } minimal: {
                ActivityArt(context: context).frame(width: 22, height: 22)
            }
            .keylineTint(context.tint.onBlack)
        }
        .emberSmartStack()
    }

    private func footnote(_ context: EmberContext) -> String {
        if context.isStale { return context.staleNote }
        if let confirm = context.state.confirm { return "\(confirm) \(EmberText.exemptions)" }
        guard let note = context.state.note else { return EmberText.caption }
        return "\(note) · \(EmberText.caption)"
    }
}

extension WidgetConfiguration {
    /// Sizes the activity for the Apple Watch Smart Stack where the OS supports it.
    func emberSmartStack() -> some WidgetConfiguration {
        if #available(iOS 18.0, *) {
            return supplementalActivityFamilies([.small])
        } else {
            return self
        }
    }
}

/// What the activity says once it is stale: it cannot change stage by itself.
private extension ActivityViewContext where Attributes == EmberActivityAttributes {
    var eyebrow: String {
        guard isStale else {
            return state.eyebrow ?? (state.isDry == true ? EmberText.dryTitle : state.phase.title)
        }
        return state.nextIsStage == true ? String(localized: "NEXT PHASE") : String(localized: "OPEN TO REFRESH")
    }

    var line: String {
        guard isStale else {
            return state.line ?? (state.isDry == true ? EmberText.drySubtitle : state.phase.subtitle)
        }
        return state.nextIsStage == true
            ? String(localized: "Next phase reached. Open to refresh.")
            : String(localized: "Open the app to refresh.")
    }

    var staleNote: String {
        let shown = state.eyebrow ?? ""
        // A dry fast never names a stage, and a window's name is not one.
        guard state.isDry != true, state.until == nil, !shown.isEmpty else { return EmberText.caption }
        return String(localized: "Last shown: \(shown.localizedLowercase) · estimate")
    }

    var tint: SurfaceTint {
        isStale ? .muted : state.tint ?? (state.isDry == true ? .dry : .stage(state.phaseRaw))
    }

    /// A warning changes at once, never with a fade.
    var isWarning: Bool { tint == .danger }

    var art: [String] {
        state.art ?? (state.isDry == true ? SpriteData.crescentLantern[0] : SpriteKind(state.phase).frames[0])
    }
}

private struct ActivityArt: View {
    let context: EmberContext

    @Environment(\.isLuminanceReduced) private var dimmed

    var body: some View {
        // A stale activity shows only the outline, so it never looks current.
        PixelGrid(rows: context.art, greenScreen: context.attributes.greenScreen,
                  outline: context.isStale || dimmed)
            .surfaceArtUpdate(context.art, atOnce: context.isWarning)
    }
}

/// Counts down to a window's end or start, otherwise up from the last meal.
private struct ActivityClock: View {
    let context: EmberContext

    var body: some View {
        if let from = context.state.from, let until = context.state.until, from <= until {
            Text(timerInterval: from...until, countsDown: true)
                .monospacedDigit()
        } else {
            Text(context.attributes.startTime, style: .timer)
                .monospacedDigit()
        }
    }
}

/// Blocky meter. Between two dates it fills by itself; it never runs toward 24 hours.
private struct ActivityMeter: View {
    let context: EmberContext
    let color: Color

    var body: some View {
        if context.isStale {
            SurfaceMeter(progress: 1, color: .gray)
        } else if let from = context.state.meterFrom, let to = context.state.meterTo, from < to {
            ProgressView(timerInterval: from...to, countsDown: false, label: { EmptyView() },
                         currentValueLabel: { EmptyView() })
                .progressViewStyle(.linear)
                .tint(color)
                .scaleEffect(x: 1, y: 2)
                .frame(height: 7)
                .mask {
                    HStack(spacing: 2) {
                        ForEach(0..<16, id: \.self) { _ in Rectangle() }
                    }
                }
                .accessibilityHidden(true)
        } else if let meter = context.state.meter {
            SurfaceMeter(progress: meter, color: color)
        }
    }
}

/// "I ATE", or "OPEN" once stale. A long fast is never ended from here.
private struct ActivityEndButton: View {
    let context: EmberContext

    var body: some View {
        if context.isStale {
            Link(destination: EmberLink.ate) { face(String(localized: "OPEN"), fill: Theme.earth, ink: Theme.cream) }
        } else {
            switch context.state.endAction {
            case .button?:
                Button(intent: ToggleFastIntent(value: false)) { ate }
                    .buttonStyle(.plain)
            case .openApp?:
                Link(destination: EmberLink.ate) { ate }
                    .accessibilityHint(Text("Opens the app, where you hold to end a long fast"))
            case EmberActivityAttributes.EndAction.none?, nil:
                EmptyView()
            }
        }
    }

    private var ate: some View { face(String(localized: "I ATE"), fill: Theme.ember, ink: Theme.onEmber) }

    private func face(_ title: String, fill: Color, ink: Color) -> some View {
        Text(title)
            .font(.emberPixel(14, bold: true, relativeTo: nil))
            .foregroundStyle(ink)
            .padding(.horizontal, 14)
            .frame(minWidth: 76, minHeight: 44)
            .background(fill, in: RoundedRectangle(cornerRadius: 10))
    }
}

struct ActivityContentView: View {
    let context: ActivityViewContext<EmberActivityAttributes>

    var body: some View {
        if #available(iOS 18.0, *) {
            ActivityFamilyView(context: context)
        } else {
            ActivityCard(context: context)
        }
    }
}

@available(iOS 18.0, *)
private struct ActivityFamilyView: View {
    let context: EmberContext
    @Environment(\.activityFamily) private var family

    var body: some View {
        if family == .small {
            SmartStackCard(context: context)
        } else {
            ActivityCard(context: context)
        }
    }
}

/// The Lock Screen card. It must stay under 160 points tall.
private struct ActivityCard: View {
    let context: EmberContext

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                ActivityArt(context: context)
                    .frame(width: 58, height: 58)
                    .padding(5)
                    .background(Theme.screen(green: context.attributes.greenScreen),
                                in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 5) {
                        Rectangle().fill(context.tint.color).frame(width: 7, height: 7)
                        Text(context.eyebrow)
                            .font(.emberPixel(11, bold: true, relativeTo: nil))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .surfaceTextUpdate(atOnce: context.isWarning)
                    }
                    ActivityClock(context: context)
                        .font(.emberDisplay(34, relativeTo: nil))
                        .lineLimit(1)
                    Text(context.line)
                        .font(.emberText(12, relativeTo: nil))
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .surfaceTextUpdate(atOnce: context.isWarning)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                ActivityEndButton(context: context)
            }
            ActivityMeter(context: context, color: context.tint.color)
            footer
        }
        .padding(12)
        .foregroundStyle(Theme.ink)
    }

    @ViewBuilder private var footer: some View {
        if let confirm = context.state.confirm, !context.isStale {
            Text("\(confirm) \(EmberText.exemptions)")
                .font(.emberText(10, relativeTo: nil))
                .foregroundStyle(Theme.muted)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        } else {
            HStack(spacing: 8) {
                Text(context.isStale ? context.staleNote : context.state.note ?? String(localized: "Since last meal"))
                    .font(.emberText(11, relativeTo: nil))
                Spacer(minLength: 0)
                Text("Estimated · not medical advice")
                    .font(.emberText(10, relativeTo: nil))
                    .foregroundStyle(Theme.muted)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
    }
}

/// Apple Watch Smart Stack: art, name and clock only.
private struct SmartStackCard: View {
    let context: EmberContext

    var body: some View {
        HStack(spacing: 8) {
            ActivityArt(context: context).frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 0) {
                Text(context.eyebrow)
                    .font(.emberPixel(11, bold: true, relativeTo: nil))
                    .surfaceTextUpdate(atOnce: context.isWarning)
                ActivityClock(context: context)
                    .font(.emberDisplay(26, relativeTo: nil))
                Text(context.state.confirm == nil || context.isStale
                     ? String(localized: "Estimate only") : String(localized: "Confirm locally"))
                    .font(.emberText(10, relativeTo: nil))
                    .foregroundStyle(Theme.muted)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
        }
        .padding(8)
        .foregroundStyle(Theme.ink)
    }
}
