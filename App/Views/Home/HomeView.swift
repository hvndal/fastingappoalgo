import SwiftUI
import UIKit

/// The home screen (design/home-v2-spec.md): a sky and trail behind one path switch. It never
/// scrolls at normal text sizes, and lays itself out from the space it is given.
struct HomeView: View {
    let open: (HomeSheet) -> Void
    /// "I ate" inside a dry window that is still open asks first.
    let askEarlyEnd: () -> Void
    /// Tells the root when the sky needs a light status bar.
    @Binding var darkSky: Bool

    @EnvironmentObject private var model: EmberModel
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.isLuminanceReduced) private var dimmed

    var body: some View {
        GeometryReader { safeArea in
            let insets = safeArea.safeAreaInsets
            GeometryReader { screen in
                timeline(size: screen.size, insets: insets)
            }
            .ignoresSafeArea()
        }
        .task(id: model.lastEnded) {
            // "Undo" stays for a few seconds, longer for people who need time to reach it.
            guard model.lastEnded != nil else { return }
            let slow = UIAccessibility.isVoiceOverRunning || UIAccessibility.isSwitchControlRunning
            try? await Task.sleep(for: .seconds(slow ? 20 : 8))
            if !Task.isCancelled { model.forgetEnded() }
        }
    }

    private func timeline(size: CGSize, insets: EdgeInsets) -> some View {
        let anchor = HomeState(snapshot: model.snapshot(at: .now)).minuteAnchor
        return TimelineView(.periodic(from: anchor, by: 60)) { _ in
            content(HomeState(snapshot: model.snapshot(at: .now)), size: size, insets: insets)
        }
    }

    @ViewBuilder
    private func content(_ state: HomeState, size: CGSize, insets: EdgeInsets) -> some View {
        let place = state.snapshot.religiousSettings.place
        let sky = SkyPhase.phase(at: state.now, place: place?.coordinate,
                                 timeZone: place?.timeZone ?? .current).forScreenshots
        let dark = colorScheme == .dark
        let needsLightStatusBar = dimmed || sky.palette(dark: dark).text == 0xF6F4EA
        Group {
            if dimmed {
                HomeDimmedView(state: state)
            } else if typeSize.isAccessibilitySize {
                LargeTextHome(state: state, sky: sky, width: size.width, safeTop: insets.top,
                              safeBottom: insets.bottom, undoVisible: undoVisible(state), actions: actions)
            } else {
                scene(state, sky: sky, layout: HomeLayout(size: size, safeTop: insets.top), safeTop: insets.top)
            }
        }
        .onChange(of: needsLightStatusBar, initial: true) { _, new in darkSky = new }
        .onChange(of: state.snapshot.phase) { old, new in
            // One quiet note, and none from 24 hours or in DEEP: nothing cheers a long fast on.
            guard state.snapshot.settings.sounds, !state.isDry, !state.isLong,
                  let old, let new, new > old, new != .deep else { return }
            Chiptune.play([659])
        }
    }

    // MARK: - Actions

    private var actions: HomeActions {
        HomeActions(choose: { choose($0) }, open: open, undo: { undo() })
    }

    private func choose(_ fasting: Bool) -> Bool {
        let snapshot = model.snapshot(at: .now)
        guard fasting != snapshot.isFasting else { return false }
        if !fasting {
            if snapshot.requiresEndConfirmation {
                // Only opens the hold-to-confirm sheet.
                model.setFasting(false)
                return false
            }
            if snapshot.isDry && snapshot.religious?.current != nil {
                askEarlyEnd()
                return false
            }
        }
        Haptics.flip(on: fasting)
        if snapshot.settings.sounds { Chiptune.play(fasting ? [523, 659, 784] : [784, 523]) }
        model.setFasting(fasting)
        announce(fasting ? String(localized: "Timer started. Not eating.")
                 : String(localized: "Timer stopped. I ate."))
        return true
    }

    private func undo() {
        model.undoEnd()
        Haptics.flip(on: true)
        announce(String(localized: "Timer restored."))
    }

    private func announce(_ message: String) {
        AccessibilityNotification.Announcement(message).post()
    }

    private func undoVisible(_ state: HomeState) -> Bool {
        guard !state.isFasting, let ended = model.lastEnded else { return false }
        return !EndGuard.requiresConfirmation(elapsedHours: ended.elapsedHours)
    }

    // MARK: - Scene

    private func scene(_ state: HomeState, sky: SkyPhase, layout: HomeLayout, safeTop: CGFloat) -> some View {
        let dark = colorScheme == .dark
        let palette = sky.palette(dark: dark)
        let skyInk = Color(hex: palette.text)
        return ZStack(alignment: .topLeading) {
            SkyWorldCanvas(size: layout.size, kind: layout.kind, headerY: layout.headerY,
                           readoutY: layout.eyebrowY, hillsTop: layout.hillsTop, grassY: layout.grassY,
                           trailY: layout.trailY, groundEnd: layout.controlFrame.maxY, sky: sky,
                           dark: dark, flat: contrast == .increased,
                           skyText: skyText(layout, safeTop: safeTop),
                           groundText: groundText(layout))
                .equatable()
            TrailCanvas(layout: layout, trail: state.trail, fog: palette.fog, fogShade: palette.fogShade)
                .equatable()

            HomeHeader(color: skyInk) { open(.settings) }
                .frame(width: layout.size.width - 2 * layout.margin, height: 56)
                .offset(x: layout.margin, y: layout.headerY)
                .accessibilityElement(children: .contain)
                .accessibilitySortPriority(100)

            column(state, layout: layout, skyInk: skyInk)

            if layout.kind == .pad, state.isFasting, !state.isDry {
                rightNow(state)
                    .frame(width: layout.cardWidth)
                    .offset(x: layout.size.width - layout.margin - layout.cardWidth, y: layout.eyebrowY + 4)
                    .accessibilitySortPriority(70)
            }

            PathSwitch(model: switchModel(state), scale: layout.controlScale) { choose($0) }
                .offset(x: layout.controlOrigin.x, y: layout.controlOrigin.y)
                .accessibilitySortPriority(60)

            footer(state, layout: layout)
        }
        .frame(width: layout.size.width, height: layout.size.height, alignment: .topLeading)
    }

    private func switchModel(_ state: HomeState) -> PathSwitch.Model {
        let settings = state.snapshot.settings
        // With the buddy switched off, Ember keeps one calm face.
        return PathSwitch.Model(isFasting: state.isFasting, station: state.station, morph: state.morph,
                                face: settings.buddy ? state.emberFace : 1, asks: state.isLong,
                                isDry: state.isDry, greenScreen: settings.greenScreen)
    }

    private func rightNow(_ state: HomeState) -> some View {
        RightNowCard(snapshot: state.snapshot) { open(.whenToStop) }
            .foregroundStyle(Theme.ink)
    }

    /// Stars stay out from behind these.
    private func skyText(_ layout: HomeLayout, safeTop: CGFloat) -> [CGRect] {
        var rects = [
            CGRect(x: 0, y: 0, width: layout.size.width, height: safeTop),
            CGRect(x: 0, y: layout.headerY, width: layout.margin + 180, height: 56),
            CGRect(x: layout.size.width - layout.margin - 44, y: layout.headerY, width: 44, height: 56),
            CGRect(x: 0, y: layout.eyebrowY, width: layout.margin + 260,
                   height: layout.numeralSize + 150),
        ]
        if layout.kind == .pad {
            rects.append(CGRect(x: layout.size.width - layout.margin - layout.cardWidth, y: layout.eyebrowY,
                                width: layout.cardWidth, height: 260))
        }
        return rects
    }

    /// Pebbles stay away from words and from the track.
    private func groundText(_ layout: HomeLayout) -> [CGRect] {
        [
            layout.leverTrackFrame,
            layout.switchLabelFrame,
            CGRect(x: layout.trailLeft, y: layout.trailY + 10,
                   width: layout.trailRight - layout.trailLeft, height: 18),
            CGRect(x: 0, y: layout.size.height - 112, width: layout.size.width, height: 100),
        ]
    }

    // MARK: Readout

    private func column(_ state: HomeState, layout: HomeLayout, skyInk: Color) -> some View {
        Group {
            if layout.kind == .wide {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        readout(state, layout: layout, skyInk: skyInk)
                        if state.isFasting && !state.isDry {
                            rightNow(state).padding(.top, 32)
                        }
                        if hasLink(state) {
                            link(state, color: skyInkOnCard(state, skyInk)).padding(.top, 8)
                        }
                    }
                    .frame(width: layout.columnWidth, alignment: .leading)
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(width: layout.columnWidth,
                       height: max(0, layout.size.height - layout.eyebrowY - 12), alignment: .top)
            } else {
                readout(state, layout: layout, skyInk: skyInk)
                    .frame(width: layout.columnWidth, alignment: .leading)
            }
        }
        .offset(x: layout.margin, y: layout.eyebrowY)
        .accessibilityElement(children: .contain)
        .accessibilitySortPriority(80)
    }

    /// In the wide column a link can sit on the dark ground, below the sky.
    private func skyInkOnCard(_ state: HomeState, _ skyInk: Color) -> Color {
        state.isFasting && !state.isDry ? skyInk : Theme.gold
    }

    private func readout(_ state: HomeState, layout: HomeLayout, skyInk: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(state.eyebrow)
                .font(.emberPixel(11, relativeTo: .caption))
                .kerning(1)
                .frame(minHeight: 12, alignment: .top)
                .padding(.leading, 2)
                .accessibilityHidden(true)
                .homeReadoutFade(state.isFasting)
            Text(state.numeral)
                .font(.emberDisplay(layout.numeralSize, relativeTo: nil))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(height: layout.numeralSize)
                .accessibilityLabel(Text(state.spokenNumeral))
                .accessibilitySortPriority(3)
                .homeReadoutFade(state.isFasting)

            if layout.isShort && (undoVisible(state) || !state.isFasting) {
                // No room under the switch: the link takes the place of this line.
                link(state, color: skyInk)
                    .frame(minHeight: 40)
                    .padding(.vertical, -2)
            } else {
                sinceRow(state)
            }

            if let caution = state.caution {
                HomeCautionCard(caution: caution, compact: layout.isShort,
                                showDetails: { open(.rightNow) },
                                showWhenToStop: { open(.whenToStop) })
            } else {
                StatusChip(chip: state.chip) { open(.rightNow) }
                if layout.kind != .wide && !layout.isShort, let line = state.stageLine {
                    Text(line)
                        .font(.emberText(14))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 6)
                }
            }
            if layout.isShort && state.isDry {
                HomeLink(title: String(localized: "Feeling unwell?"), color: skyInk) { open(.unwell) }
            }
        }
        .foregroundStyle(skyInk)
    }

    private func sinceRow(_ state: HomeState) -> some View {
        HStack(spacing: 8) {
            Text(state.sinceText)
                .font(.emberText(16, weight: .semibold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilitySortPriority(2)
                .homeReadoutFade(state.isFasting)
            if state.canEdit {
                Button { open(.backdate) } label: { rowLink(String(localized: "Edit")) }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Edit start time"))
            }
            if state.showsTimesLink {
                Button { open(.religious) } label: { rowLink(String(localized: "Times")) }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("City and fasting times"))
            }
        }
        .frame(minHeight: 40)
    }

    private func rowLink(_ title: String) -> some View {
        Text(title)
            .font(.emberText(16, weight: .semibold))
            .underline()
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
            .padding(.vertical, -2)
    }

    // MARK: Footer

    private func hasLink(_ state: HomeState) -> Bool {
        undoVisible(state) || !state.isFasting || state.isDry
    }

    /// The one link: undo just after ending, otherwise backdating or help in a dry fast.
    @ViewBuilder
    private func link(_ state: HomeState, color: Color) -> some View {
        if undoVisible(state) {
            HomeLink(title: String(localized: "Undo"), color: color, fill: true) { undo() }
                .accessibilityHint(Text("Restores the start time"))
        } else if !state.isFasting {
            HomeLink(title: String(localized: "I stopped eating earlier"), color: color, fill: true) {
                open(.backdate)
            }
        } else if state.isDry {
            HomeLink(title: String(localized: "Feeling unwell?"), color: color, fill: true) { open(.unwell) }
        }
    }

    private func footer(_ state: HomeState, layout: HomeLayout) -> some View {
        let wide = layout.kind == .wide
        let width = wide ? layout.controlFrame.width : layout.size.width - 2 * layout.margin
        // A longer caption grows upward from nearer the bottom edge.
        let bottom: CGFloat = wide ? (state.captionIsLong ? 8 : 27)
            : (state.captionIsLong ? 28 : layout.isShort ? 34 : 38)
        return VStack(spacing: 5) {
            if !wide && !layout.isShort && hasLink(state) {
                link(state, color: Theme.gold)
            }
            Text(state.caption)
                .font(.emberText(state.captionIsLong ? 11 : 12, relativeTo: .caption2))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(Theme.glassText)
                .accessibilitySortPriority(-1)
        }
        .frame(width: width)
        .padding(.bottom, bottom)
        .frame(width: layout.size.width, height: layout.size.height,
               alignment: wide ? .bottomTrailing : .bottom)
        .offset(x: wide ? -(layout.size.width - layout.controlFrame.maxX) : 0)
        .accessibilityElement(children: .contain)
        .accessibilitySortPriority(40)
    }
}
