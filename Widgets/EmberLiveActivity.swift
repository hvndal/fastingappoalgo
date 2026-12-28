import ActivityKit
import SwiftUI
import WidgetKit

struct EmberLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: EmberActivityAttributes.self) { context in
            ActivityContentView(context: context)
                .activityBackgroundTint(Theme.screen(green: context.attributes.greenScreen))
                .activitySystemActionForegroundColor(Theme.glassText)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    sprite(context).frame(width: 52, height: 52)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.attributes.startTime, style: .timer)
                        .font(.title3.monospacedDigit())
                        .multilineTextAlignment(.trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 2) {
                        Text(label(context)).font(.pixelLabel(.headline))
                        Text("Estimate only, not medical advice.").font(.caption2).foregroundStyle(.secondary)
                    }
                }
            } compactLeading: {
                sprite(context).frame(width: 22, height: 22)
            } compactTrailing: {
                Text(context.attributes.startTime, style: .timer)
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
                    .frame(width: 56)
            } minimal: {
                sprite(context).frame(width: 22, height: 22)
            }
        }
        .emberSmartStack()
    }

    private func sprite(_ context: ActivityViewContext<EmberActivityAttributes>) -> some View {
        PixelSpriteView(kind: context.state.sprite, greenScreen: context.attributes.greenScreen)
    }

    private func label(_ context: ActivityViewContext<EmberActivityAttributes>) -> String {
        context.state.label(isStale: context.isStale)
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

private extension EmberActivityAttributes.ContentState {
    var sprite: SpriteKind { isDry == true ? .crescentLantern : SpriteKind(phase) }

    func label(isStale: Bool) -> String {
        if isDry == true { return isStale ? String(localized: "Window ended") : EmberText.dryTitle }
        return isStale ? String(localized: "Next phase reached") : phase.title
    }

    func detail(isStale: Bool) -> String {
        if isStale { return String(localized: "Open the app to refresh") }
        return isDry == true ? EmberText.drySubtitle : phase.subtitle
    }
}

struct ActivityContentView: View {
    let context: ActivityViewContext<EmberActivityAttributes>

    var body: some View {
        HStack(spacing: 14) {
            PixelSpriteView(kind: context.state.sprite, greenScreen: context.attributes.greenScreen)
                .frame(width: 64, height: 64)
            VStack(alignment: .leading, spacing: 2) {
                Text(context.state.label(isStale: context.isStale))
                    .font(.pixelLabel(.headline))
                Text(context.attributes.startTime, style: .timer)
                    .font(.title.monospacedDigit())
                Text(context.state.detail(isStale: context.isStale))
                    .font(.caption)
                Text("Estimate only").font(.caption2).opacity(0.6)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .foregroundStyle(Theme.glassText)
    }
}
