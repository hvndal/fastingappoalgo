import SwiftUI

/// Stage name and hour window only, no claims. Tapping it opens the Right now sheet.
struct StatusChip: View {
    let chip: HomeState.Chip
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    swatch
                    name
                    detail
                    arrow
                }
                HStack(spacing: 8) {
                    swatch
                    VStack(alignment: .leading, spacing: 2) {
                        name
                        detail
                    }
                    arrow
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(minHeight: 44)
            .background(Theme.card)
            .overlay(Rectangle().strokeBorder(Theme.ink, lineWidth: 2))
            .contentShape(Rectangle())
        }
        .buttonStyle(EmberPressStyle())
        .accessibilityLabel(Text("\(chip.spoken). Show details"))
    }

    private var swatch: some View {
        chip.swatch.frame(width: 10, height: 10)
    }

    private var name: some View {
        Text(chip.name)
            .font(.emberPixel(12, bold: true, relativeTo: .caption))
            .kerning(0.5)
            .foregroundStyle(Theme.ink)
    }

    private var detail: some View {
        Text(chip.detail)
            .font(.emberPixel(11, relativeTo: .caption))
            .kerning(0.5)
            .foregroundStyle(Theme.muted)
    }

    private var arrow: some View {
        Text(verbatim: "›")
            .font(.emberText(16, weight: .semibold))
            .foregroundStyle(Theme.ink)
    }
}

/// Stands in for the chip and the stage line on a long fast.
struct HomeCautionCard: View {
    let caution: HomeState.Caution
    /// Tighter padding for short screens.
    var compact = false
    let showDetails: () -> Void
    let showWhenToStop: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 0 : 4) {
            Button(action: showDetails) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(caution.header)
                        .font(.emberPixel(12, bold: true, relativeTo: .caption))
                        .kerning(0.5)
                        .foregroundStyle(Theme.danger)
                    Text(caution.body)
                        .font(.emberText(compact ? 12 : 14))
                        .foregroundStyle(Theme.ink)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .accessibilityHint(Text("Show details"))
            Button(action: showWhenToStop) {
                Text("When to stop ›")
                    .font(.emberText(16, weight: .semibold))
                    .foregroundStyle(Theme.emberText)
                    .frame(minHeight: compact ? 32 : 44)
                    .contentShape(Rectangle().inset(by: compact ? -6 : 0))
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 14)
        .padding(.top, compact ? 8 : 12)
        .padding(.bottom, compact ? 2 : 4)
        .background {
            // The padding opens the details too; VoiceOver uses the button above.
            Theme.card.onTapGesture(perform: showDetails).accessibilityHidden(true)
        }
        .overlay(Rectangle().strokeBorder(Theme.danger, lineWidth: 2).allowsHitTesting(false))
    }
}
