import SwiftUI

struct ReligiousJewishCalendarView: View {
    @EnvironmentObject private var model: EmberModel

    private struct Upcoming: Identifiable {
        let fast: JewishFast
        let day: Date
        var id: JewishFast { fast }
    }

    var body: some View {
        TimelineView(.everyMinute) { _ in
            let upcoming = upcomingFasts()

            ReligiousScreen(title: String(localized: "Jewish fast days")) {
                ReligiousHeadline(String(localized: "DATES AHEAD"))
                ForEach(Array(upcoming.enumerated()), id: \.element.id) { index, item in
                    NavigationLink(value: ReligiousRoute.jewishFast(item.fast)) {
                        row(item, number: index + 1)
                    }
                    .buttonStyle(.plain)
                }
                ReligiousNote(String(localized: "Open a fast day for its times and reminders."), centered: true)
            }
        }
    }

    private func upcomingFasts() -> [Upcoming] {
        var result: [Upcoming] = []
        for fast in JewishFast.allCases {
            if let day = ReligiousTimes.nextDay(of: fast, settings: model.religious, now: .now) {
                result.append(Upcoming(fast: fast, day: day))
            }
        }
        return result.sorted { $0.day < $1.day }
    }

    private func row(_ item: Upcoming, number: Int) -> some View {
        let following = ReligiousTimes.follows(item.fast, selectedMode: model.selectedMode)
        return HStack(spacing: 12) {
            Text(verbatim: "\(number)")
                .font(.emberPixel(11, bold: true, relativeTo: .caption))
                .foregroundStyle(Theme.onEmber)
                .frame(width: 26, height: 26)
                .background(Theme.ember, in: RoundedRectangle(cornerRadius: 9))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.fast.title).font(.emberText(16, weight: .semibold, relativeTo: .body))
                Text(subtitle(item))
                    .font(.emberText(14, relativeTo: .callout))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(ReligiousTimes.day(item.day, model.religious).uppercased())
                .font(.emberDisplay(24, relativeTo: .title3))
                .foregroundStyle(Theme.emberText)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 60)
        .religiousCard(border: following ? Theme.ember : Theme.line, width: following ? 2 : 1)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(following ? String(localized: "Reminders on") : ""))
    }

    private func subtitle(_ item: Upcoming) -> String {
        guard item.fast.isMajor else { return String(localized: "Dawn to nightfall") }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = ReligiousTimes.zone(model.religious)
        let eve = calendar.date(byAdding: .day, value: -1, to: item.day) ?? item.day
        return String(localized: "Begins the evening of \(ReligiousTimes.day(eve, model.religious))")
    }
}

/// One fast day: the timer screen while it is the followed fast that matters now, otherwise
/// what to know before it.
struct ReligiousJewishFastView: View {
    let fast: JewishFast

    @EnvironmentObject private var model: EmberModel

    init(fast: JewishFast) { self.fast = fast }

    var body: some View {
        TimelineView(.everyMinute) { _ in
            if isLive(model.snapshot(at: .now)) {
                ReligiousActiveView(mode: model.selectedMode == ReligiousMode.yomKippurID
                                    ? .jewish(.yomKippur) : .jewish(nil))
            } else {
                eve(model.snapshot(at: .now))
            }
        }
    }

    private func isLive(_ snapshot: EmberSnapshot) -> Bool {
        guard ReligiousTimes.follows(fast, selectedMode: model.selectedMode),
              let window = ReligiousMoment(snapshot).window else { return false }
        return ReligiousTimes.jewishFast(for: window, settings: model.religious) == fast
    }

    private func eve(_ snapshot: EmberSnapshot) -> some View {
        let following = ReligiousTimes.follows(fast, selectedMode: model.selectedMode)
        let window = ReligiousTimes.window(of: fast, settings: model.religious, endingAfter: snapshot.now)
        return ReligiousScreen(title: fast.title) {
            ReligiousEveContent(fast: fast, window: window, snapshot: snapshot)
        } bottom: {
            if following {
                ReligiousNote(model.selectedMode == ReligiousMode.yomKippurID
                              ? String(localized: "You are following Yom Kippur.")
                              : String(localized: "You are following all fast days."), centered: true)
                ReligiousButton(title: String(localized: "TURN OFF"), isPrimary: false) {
                    model.stopReligiousMode()
                }
            } else {
                ReligiousButton(title: String(localized: "FOLLOW ALL FAST DAYS")) {
                    model.startReligiousMode(ReligiousMode.jewishFastsID)
                }
                if fast == .yomKippur {
                    ReligiousButton(title: String(localized: "ONLY YOM KIPPUR"), isPrimary: false) {
                        model.startReligiousMode(ReligiousMode.yomKippurID)
                    }
                }
            }
        }
    }
}

/// The evening or night before: how long is left, and the quiet advice.
struct ReligiousEveContent: View {
    let fast: JewishFast
    let window: FastWindow?
    let snapshot: EmberSnapshot

    @EnvironmentObject private var model: EmberModel

    init(fast: JewishFast, window: FastWindow?, snapshot: EmberSnapshot) {
        self.fast = fast
        self.window = window
        self.snapshot = snapshot
    }

    var body: some View {
        if let window {
            let now = snapshot.now
            let inside = window.contains(now)
            let toStart = window.start.timeIntervalSince(now)

            hero(window, inside: inside)
            ReligiousHeadline(headline(inside: inside))
            ReligiousNote(timesLine(window, inside: inside))
            // Only ahead of the window, and never while a dry fast is running.
            if !inside && toStart > 0 && toStart <= 24 * 3600 && snapshot.allowsDrinkPrompts {
                ReligiousCard(title: fast.isMajor ? String(localized: "Before sunset") : String(localized: "Before dawn"),
                              icon: SpriteData.waterGlass,
                              text: String(localized: "Drink water steadily and eat a filling meal."))
            }
            ReligiousCard(title: String(localized: "On medicines?"), isWarning: true,
                          text: String(localized: "Ask your doctor before fasting. Many traditions exempt people who are ill."))
            // Reminders are only sent for a fast that is followed, so the switch is not offered
            // for one that is not.
            if ReligiousTimes.follows(fast, selectedMode: model.selectedMode) {
                ReligiousToggleRow(title: String(localized: "Remind me 1 hour before"),
                                   subtitle: String(localized: "One quiet notification"),
                                   isOn: model.religiousReminder(\.startReminder))
            }
        } else {
            ReligiousCard(title: String(localized: "No times to show"),
                          text: String(localized: "Sun times could not be worked out here. Try a nearby city."))
            ReligiousPlaceRow()
        }
    }

    private func headline(inside: Bool) -> String {
        if inside { return String(localized: "HAPPENING NOW") }
        return fast.isMajor ? String(localized: "BEGINS AT SUNSET") : String(localized: "BEGINS AT DAWN")
    }

    private func hero(_ window: FastWindow, inside: Bool) -> some View {
        let now = snapshot.now
        let far = window.start.timeIntervalSince(now) > 36 * 3600
        let target = inside ? window.end : window.start
        let days = ReligiousTimes.daysUntil(window.start, model.religious, now: now)
        let value = far ? "\(days)" : ReligiousTimes.countdown(to: target, now: now)
        let caption: String
        if far {
            caption = String(localized: "days to go")
        } else if inside {
            caption = String(localized: "until nightfall")
        } else {
            caption = fast.isMajor ? String(localized: "until sunset") : String(localized: "until dawn")
        }
        let spokenValue = far ? value : ReligiousTimes.spokenCountdown(to: target, now: now)

        return HStack(spacing: 16) {
            ReligiousSprite(frames: SpriteData.twoCandles)
                .frame(width: 112, height: 112)
                .padding(8)
                .background(Theme.glass, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(Color(light: 0xD6CBB8, dark: 0x332E2B), lineWidth: 6))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.emberDisplay(72))
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                Text(caption)
                    .font(.emberText(20, weight: .semibold, relativeTo: .title3))
                    .foregroundStyle(Theme.muted)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "\(spokenValue) \(caption)"))
            Spacer(minLength: 0)
        }
    }

    private func timesLine(_ window: FastWindow, inside: Bool) -> String {
        let settings = model.religious
        let place = settings.place?.name ?? ""
        if inside {
            return String(localized: "Nightfall \(ReligiousTimes.time(window.end, settings)) · \(place)")
        }
        let day = ReligiousTimes.day(window.start, settings)
        let time = ReligiousTimes.time(window.start, settings)
        return fast.isMajor
            ? String(localized: "\(day) · Sunset \(time) · \(place)")
            : String(localized: "\(day) · Dawn \(time) · \(place)")
    }
}
