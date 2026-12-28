import SwiftUI

/// The fasting styles, presented as a sheet. Settings pushes `StylesList` instead.
struct PresetsView: View {
    var body: some View {
        NavigationStack { StylesList() }
    }
}

/// One list of every style. Needs to sit inside a navigation stack.
struct StylesList: View {
    @EnvironmentObject private var model: EmberModel
    @State private var pending: Preset?
    @State private var showsReligious = false

    var body: some View {
        ScreenScaffold(String(localized: "Fasting styles")) {
            ScreenEyebrow(String(localized: "DAILY"))
            ForEach(presets(.daily)) { row($0) }

            ScreenEyebrow(String(localized: "WEEKLY"))
            ForEach(presets(.weekly)) { row($0) }

            ScreenEyebrow(String(localized: "EXTENDED · TALK TO YOUR DOCTOR FIRST"))
            ForEach(presets(.extended)) { row($0) }

            ScreenEyebrow(String(localized: "WITH SOME FOOD · INFO ONLY, NO TIMER"))
            ForEach(presets(.withFood)) { preset in
                NavigationLink { StyleInfoView(preset: preset) } label: {
                    ScreenRow(preset.name, detail: preset.blurb) {
                        StyleBadge(preset: preset)
                    } trailing: {
                        ScreenChevron()
                    }
                }
                .buttonStyle(EmberPressStyle())
            }

            ScreenEyebrow(String(localized: "YOUR OWN"))
            NavigationLink { CustomTargetView() } label: {
                let preset = Presets.preset(id: Presets.customID)
                let selected = model.selectedMode == preset.id
                ScreenRow(preset.name,
                          detail: selected ? String(localized: "Now \(model.settings.customHours) hours")
                              : preset.blurb,
                          highlighted: selected) {
                    StyleBadge(preset: preset)
                } trailing: {
                    ScreenChevron()
                }
            }
            .buttonStyle(EmberPressStyle())
            .accessibilityAddTraits(model.selectedMode == Presets.customID ? .isSelected : [])

            ScreenEyebrow(String(localized: "RELIGIOUS"))
            ForEach(religiousPresets) { religiousRow($0) }
            ScreenCaption(text: EmberText.confirmTimes)
            ScreenCaption(text: EmberText.exemptions)

            Text("Multi-day dry fasts and water fasts beyond 72 hours are deliberately left out.")
                .font(.emberText(12, relativeTo: .caption))
                .foregroundStyle(Theme.muted)
            ScreenCaption()
        }
        .sheet(isPresented: $showsReligious) { ReligiousHomeView() }
        .alert("Talk to your doctor first", isPresented: Binding(
            get: { pending != nil }, set: { if !$0 { pending = nil } })) {
            Button("I’ve asked my doctor") {
                if let pending { model.select(pending) }
                pending = nil
            }
            Button("Not now", role: .cancel) { pending = nil }
        } message: {
            Text(LongFastAdvice.message)
        }
    }

    private func presets(_ group: PresetGroup) -> [Preset] {
        Presets.all.filter { $0.group == group }
    }

    /// Yom Kippur is reached through the Jewish fast days.
    private var religiousPresets: [Preset] {
        let order = [ReligiousMode.ramadanID, ReligiousMode.jewishFastsID, ReligiousMode.customWindowID,
                     "lent", "ekadashi", "navratri", "paryushan", "orthodox"]
        return order.map { Presets.preset(id: $0) }
    }

    private func row(_ preset: Preset) -> some View {
        let selected = preset.id == model.selectedMode
        return Button {
            if preset.needsDoctorConfirmation && !selected { pending = preset } else { model.select(preset) }
        } label: {
            ScreenRow(preset.name, detail: preset.blurb, highlighted: selected) {
                StyleBadge(preset: preset)
            } trailing: {
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Theme.emberText)
                } else {
                    ScreenChevron()
                }
            }
        }
        .buttonStyle(EmberPressStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func religiousRow(_ preset: Preset) -> some View {
        let selected = preset.id == model.selectedMode
            || (preset.id == ReligiousMode.jewishFastsID && model.selectedMode == ReligiousMode.yomKippurID)
        return Button { showsReligious = true } label: {
            ScreenRow(preset.name, detail: preset.blurb, highlighted: selected) {
                StyleBadge(preset: preset)
            } trailing: {
                ScreenChevron()
            }
        }
        .buttonStyle(EmberPressStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

enum LongFastAdvice {
    static var message: String {
        String(localized: "Ask your doctor before a long fast if you are pregnant or breastfeeding; have or had an eating disorder; have diabetes; have heart, kidney or liver disease; take regular medicines (especially for blood sugar, blood pressure or heart, water pills, SGLT2 medicines, or any taken with food); are at high risk of bone loss or falls; are underweight or under 18; or are older and frail. If you are breastfeeding or take an SGLT2 medicine, do not fast unless your doctor says so.")
    }
}

/// The little dark square in front of a style: its hours, or a picture.
struct StyleBadge: View {
    let preset: Preset

    var body: some View {
        Group {
            if let rows = sprite {
                PixelGrid(rows: rows).padding(3)
            } else {
                Text(verbatim: label)
                    .font(.emberPixel(11, bold: true, relativeTo: nil))
                    .foregroundStyle(Theme.glassText)
            }
        }
        .frame(width: 36, height: 36)
        .background(Theme.glass, in: RoundedRectangle(cornerRadius: 8))
        .accessibilityHidden(true)
    }

    private var sprite: [String]? {
        switch preset.id {
        case "early": return SpriteData.sunrise[0]
        case "sunset": return SpriteData.sunset[0]
        case "fmd": return SpriteData.soupPot[0]
        case "psmf", "fat-fast": return SpriteData.boiledEgg[0]
        case "juice": return SpriteData.appleAndHoney[0]
        case "broth": return SpriteData.brothBowl[0]
        case "daniel": return SpriteData.forkAndSpoon[0]
        case ReligiousMode.ramadanID: return SpriteData.crescentLantern[0]
        case ReligiousMode.jewishFastsID: return SpriteData.twoCandles[0]
        case ReligiousMode.customWindowID: return SpriteData.sunset[0]
        case "lent": return SpriteData.breadLoaf[0]
        case "ekadashi": return SpriteData.soupPot[0]
        case "navratri": return SpriteData.appleAndHoney[0]
        case "paryushan": return SpriteData.sunrise[0]
        case "orthodox": return SpriteData.brothBowl[0]
        default: return nil
        }
    }

    private var label: String {
        switch preset.id {
        case Presets.openID: return "ANY"
        case Presets.customID: return "+/-"
        case "5-2": return "5:2"
        case "4-3": return "4:3"
        case "adf": return "1:1"
        default:
            if preset.id.contains("-"), let first = preset.id.split(separator: "-").first, Int(first) != nil {
                return String(first)
            }
            return preset.targetHours.map(String.init) ?? "ANY"
        }
    }
}

/// Pick a length from 8 to 72 hours. Longer than a day asks about a doctor first.
struct CustomTargetView: View {
    @EnvironmentObject private var model: EmberModel
    @Environment(\.dismiss) private var dismiss
    @State private var chosen: Int?
    @State private var confirming = false

    private var hours: Int {
        let range = Presets.customHoursRange
        return min(max(chosen ?? model.settings.customHours, range.lowerBound), range.upperBound)
    }

    private var isLong: Bool { Double(hours) > EndGuard.confirmationHours }

    var body: some View {
        ScreenScaffold(String(localized: "Custom fast")) {
            VStack(spacing: 4) {
                ScreenEyebrow(String(localized: "FAST FOR"))
                Text("\(hours)h")
                    .font(.emberDisplay(96))
                    .monospacedDigit()
                Text(summary)
                    .font(.emberText(14))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)

            HStack(spacing: 12) {
                key(String(localized: "− 1 HOUR"), step: -1)
                key(String(localized: "+ 1 HOUR"), step: 1)
            }

            if isLong {
                ScreenWarningCard(
                    title: String(localized: "Talk to your doctor first"),
                    text: String(localized: "Fasts longer than a day are not for everyone. Start light when you finish."))
            }

            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(milestones.enumerated()), id: \.offset) { index, milestone in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(verbatim: "\(index + 1)")
                            .font(.emberPixel(11, bold: true, relativeTo: nil))
                            .foregroundStyle(milestone.past ? Theme.ink : Theme.onEmber)
                            .frame(width: 24, height: 24)
                            .background(milestone.past ? Theme.card : Theme.ember,
                                        in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(milestone.past ? Theme.ink : Theme.ember))
                        Text("\(milestone.hour)h")
                            .font(.emberPixel(11, relativeTo: .caption))
                            .frame(width: 36, alignment: .leading)
                        Text(milestone.text).font(.emberText(14))
                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .combine)
                }
            }

            Button {
                if isLong { confirming = true } else { use() }
            } label: {
                if isLong {
                    Text("CONTINUE")
                } else {
                    Text("USE \(hours) HOURS")
                }
            }
            .buttonStyle(ScreenButtonStyle())
            ScreenCaption()
        }
        .alert("Talk to your doctor first", isPresented: $confirming) {
            Button("I’ve asked my doctor") { use() }
            Button("Not now", role: .cancel) {}
        } message: {
            Text(LongFastAdvice.message)
        }
    }

    private var summary: String {
        if isLong { return String(localized: "Longer than a day. Please read this first.") }
        let eating = 24 - hours
        if hours == Presets.customHoursRange.lowerBound {
            return String(localized: "Eating window \(eating) hours · shortest you can pick")
        }
        return String(localized: "Eating window \(eating) hours · range 8 to 72")
    }

    private func key(_ title: String, step: Int) -> some View {
        let next = hours + step
        let allowed = Presets.customHoursRange.contains(next)
        return Button {
            chosen = next
        } label: {
            Text(title)
                .font(.emberPixel(16, bold: true, relativeTo: .headline))
                .foregroundStyle(Theme.cream)
                .frame(maxWidth: .infinity, minHeight: 80)
                .background(Theme.earth, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .disabled(!allowed)
        .opacity(allowed ? 1 : 0.4)
        .accessibilityLabel(step > 0 ? Text("One hour more") : Text("One hour less"))
    }

    private var milestones: [(hour: Int, text: String, past: Bool)] {
        func start(_ phase: FastingPhase) -> Int {
            Int(PhaseEngine.startHour(of: phase, heavyCarbs: model.heavyCarbs))
        }
        if isLong {
            var list: [(hour: Int, text: String, past: Bool)] = [
                (start(.ketosis), String(localized: "Ketones usually rising"), false),
                (24, String(localized: "Past a day. Longer is not better."), false),
            ]
            if hours >= 36 { list.append((36, String(localized: "Start light when you break it"), false)) }
            return list
        }
        let windows: [(Int, String)] = [
            (0, String(localized: "Digesting and refueled")),
            (start(.settling), String(localized: "Insulin and glucose calming")),
            (start(.fatBurn), String(localized: "Shifting toward stored fuel")),
            (start(.ketosis), String(localized: "Ketones usually rising")),
        ]
        var list: [(hour: Int, text: String, past: Bool)] = []
        for (hour, text) in windows {
            if hour < hours {
                list.append((hour, text, false))
            } else {
                list.append((hour, String(localized: "\(text), past your target"), true))
                break
            }
        }
        return list
    }

    private func use() {
        model.update { $0.customHours = hours }
        model.select(Presets.preset(id: Presets.customID))
        dismiss()
    }
}

/// Styles that include food: a description and who should ask a doctor. No timer.
struct StyleInfoView: View {
    private let preset: Preset

    @Environment(\.dismiss) private var dismiss

    init(preset: Preset) {
        self.preset = preset
    }

    var body: some View {
        ScreenScaffold(preset.name) {
            ScreenGlass {
                if let rows {
                    PixelGrid(rows: rows).frame(width: 96, height: 96)
                }
            }
            ScreenEyebrow(String(localized: "INFO ONLY · NO TIMER"), color: Theme.emberText)
            Text(about).font(.emberText(16))
            ScreenCard {
                Text("Good to know")
                    .font(.emberText(20, weight: .semibold, relativeTo: .title3))
                    .accessibilityAddTraits(.isHeader)
                Text(goodToKnow).font(.emberText(16))
            }
            ScreenCard(border: Theme.danger, borderWidth: 2) {
                Text("Ask a doctor first if")
                    .font(.emberText(20, weight: .semibold, relativeTo: .title3))
                    .foregroundStyle(Theme.danger)
                    .accessibilityAddTraits(.isHeader)
                DoctorFirstList()
                Text(EmberText.doNotFast).font(.emberText(14, weight: .semibold))
            }
            Button("BACK TO STYLES") { dismiss() }
                .buttonStyle(ScreenButtonStyle(primary: false))
            ScreenCaption()
        }
    }

    private var rows: [String]? {
        switch preset.id {
        case "fmd": return SpriteData.soupPot[0]
        case "psmf", "fat-fast": return SpriteData.boiledEgg[0]
        case "juice": return SpriteData.appleAndHoney[0]
        case "broth": return SpriteData.brothBowl[0]
        case "daniel": return SpriteData.forkAndSpoon[0]
        default: return nil
        }
    }

    private var about: String {
        switch preset.id {
        case "fmd": return String(localized: "A few days of small, mostly plant meals planned in advance. Often sold as kits.")
        case "psmf": return String(localized: "Very low-energy days built on lean protein, such as fish, poultry or egg whites.")
        case "fat-fast": return String(localized: "A few days of mostly fatty food, and very little of it.")
        case "juice": return String(localized: "Juice in place of meals. It is low in protein and can raise blood sugar quickly.")
        case "broth": return String(localized: "Warm broth in place of meals. It gives some protein and salt.")
        case "daniel": return String(localized: "A plant-only eating period from Christian practice, often 10 or 21 days.")
        default: return preset.blurb
        }
    }

    private var goodToKnow: String {
        switch preset.id {
        case "fmd": return String(localized: "You still eat each day, so there is no fasting timer.")
        case "psmf": return String(localized: "It is usually done with medical supervision.")
        case "fat-fast": return String(localized: "There is little research behind it. If you feel unwell, eat a normal meal.")
        case "juice": return String(localized: "Take extra care with diabetes. Ask a doctor before trying it.")
        case "broth": return String(localized: "Watch the salt with blood pressure, kidney or heart problems.")
        case "daniel": return String(localized: "Your church may have its own guidance on what to eat.")
        default: return String(localized: "You still eat each day, so there is no fasting timer.")
        }
    }
}
