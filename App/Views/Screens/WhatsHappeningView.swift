import SwiftUI

/// Hour by hour: what is likely happening, and how the home art changes. For food fasts only.
/// Works pushed or presented as a sheet.
struct WhatsHappeningView: View {
    @EnvironmentObject private var model: EmberModel
    @State private var sheet: Sheet?

    private enum Sheet: String, Identifiable {
        case whenToStop, ketosis
        var id: String { rawValue }
    }

    var body: some View {
        let snapshot = model.snapshot(at: .now)
        let nowHour = snapshot.isFasting && !snapshot.isDry ? Int(snapshot.elapsedHours) : nil
        ScreenScaffold(String(localized: "What's happening"), scrollTarget: nowHour.map { target($0) }) {
            if snapshot.isDryFasting {
                Text("Dry religious fasts use their own screens. At any hour, if you feel faint, confused or very unwell, end your fast and get medical help.")
                    .font(.emberText(16))
            } else {
                intro
                ForEach(StageCopy.allCases) { stage in
                    if stage == .end {
                        endCard(stage, heavyCarbs: snapshot.heavyCarbs)
                    } else {
                        stageCard(stage, heavyCarbs: snapshot.heavyCarbs)
                        if !stage.isCaution {
                            ForEach(Array(stage.hours(heavyCarbs: snapshot.heavyCarbs)), id: \.self) { hour in
                                hourRow(hour, stage: stage, heavyCarbs: snapshot.heavyCarbs,
                                        isNow: hour == nowHour)
                            }
                        }
                    }
                }
                ScreenCaption()
            }
        } footer: {
            VStack(spacing: 4) {
                Button { sheet = .whenToStop } label: {
                    ScreenLinkLabel(title: String(localized: "When to stop"))
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity)
            .background(Theme.paper)
            .overlay(alignment: .top) { Theme.line.frame(height: 1) }
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .whenToStop: WhenToStopView()
            case .ketosis: KetosisView()
            }
        }
    }

    /// The row for a whole hour, or the card of the stretch that hour falls in.
    private func target(_ hour: Int) -> String {
        let stage = StageCopy.current(elapsedHours: Double(hour), heavyCarbs: model.heavyCarbs)
        return stage.isCaution ? "stage-\(stage.id)" : "hour-\(hour)"
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScreenEyebrow(String(localized: "WHAT IS LIKELY HAPPENING"))
            Text("Hour by hour")
                .font(.emberDisplay(44))
                .accessibilityAddTraits(.isHeader)
            Text("Estimated from time only, for food fasts where water is allowed. Dry religious fasts use their own screens. At any hour, if you feel faint, confused or very unwell, end your fast and get medical help.")
                .font(.emberText(14))
        }
    }

    private func stageCard(_ stage: StageCopy, heavyCarbs: Bool) -> some View {
        ScreenCard(border: stage.isCaution ? Theme.danger : Theme.line,
                   borderWidth: stage.isCaution ? 2 : 1) {
            HStack(spacing: 6) {
                Rectangle().fill(Theme.color(for: stage.phase)).frame(width: 10, height: 10)
                    .accessibilityHidden(true)
                ScreenEyebrow(stage.rangeLabel(heavyCarbs: heavyCarbs),
                              color: stage.isCaution ? Theme.danger : Theme.muted)
            }
            Text(stage.headline)
                .font(.emberText(16, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            Text(stage.body).font(.emberText(14))
            if let howSure = stage.howSure {
                Text(howSure)
                    .font(.emberText(12, relativeTo: .caption))
                    .foregroundStyle(Theme.muted)
            }
            SourceLink(stage: stage)
            if stage == .ketosis {
                Button { sheet = .ketosis } label: {
                    ScreenLinkLabel(title: String(localized: "What is ketosis?"))
                }
                .buttonStyle(.plain)
            }
        }
        .id("stage-\(stage.id)")
    }

    private func endCard(_ stage: StageCopy, heavyCarbs: Bool) -> some View {
        ScreenCard(border: Theme.danger, borderWidth: 2) {
            Text(stage.rangeLabel(heavyCarbs: heavyCarbs))
                .font(.emberPixel(16, bold: true, relativeTo: .headline))
                .foregroundStyle(Theme.danger)
            Text(stage.body).font(.emberText(16, weight: .semibold))
        }
        .id("stage-\(stage.id)")
    }

    private func hourRow(_ hour: Int, stage: StageCopy, heavyCarbs: Bool, isNow: Bool) -> some View {
        let progress = Morph.progress(elapsedHours: Double(hour), heavyCarbs: heavyCarbs)
        let sprite = SpriteKind(stage.phase)
        return HStack(spacing: 12) {
            Text("\(hour)h")
                .font(.emberText(16, weight: .semibold))
                .frame(width: 40, alignment: .leading)
            ScreenArtTile(rows: sprite.frame(0, morph: progress), size: 56)
            VStack(alignment: .leading, spacing: 2) {
                if isNow { ScreenEyebrow(String(localized: "NOW"), color: Theme.emberText) }
                Text(artLine(hour, stage: stage, heavyCarbs: heavyCarbs, progress: progress))
                    .font(.emberText(14))
            }
            Spacer(minLength: 0)
        }
        .padding(isNow ? 10 : 0)
        .background {
            if isNow {
                RoundedRectangle(cornerRadius: 12).fill(Theme.card)
                RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.ember, lineWidth: 2)
            }
        }
        .accessibilityElement(children: .combine)
        .id("hour-\(hour)")
    }

    private func artLine(_ hour: Int, stage: StageCopy, heavyCarbs: Bool, progress: Double) -> String {
        let first = hour == stage.hours(heavyCarbs: heavyCarbs).lowerBound
        let percent = Int(progress * 100)
        switch stage {
        case .fed:
            return first ? String(localized: "Art: the meal bowl.")
                : String(localized: "Art \(percent)% of the way to the embers.")
        case .settling:
            return first ? String(localized: "Art: the embers.")
                : String(localized: "Art \(percent)% of the way to the flame.")
        case .fatBurn:
            return first ? String(localized: "Art: the flame.")
                : String(localized: "Art \(percent)% of the way to the spark.")
        default:
            // From ketosis on the art holds still: nothing counts down toward 24 hours.
            return first ? String(localized: "Art: the spark.")
                : String(localized: "The spark stays the same. No countdown.")
        }
    }
}
