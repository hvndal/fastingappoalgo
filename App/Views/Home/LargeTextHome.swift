import SwiftUI

/// Home at accessibility text sizes: a scrolling column, the world cut to a banner, and the two
/// places as full-width rows that grow with their words.
struct LargeTextHome: View {
    let state: HomeState
    let sky: SkyPhase
    let width: CGFloat
    let safeTop: CGFloat
    let safeBottom: CGFloat
    let undoVisible: Bool
    let actions: HomeActions

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                banner
                VStack(alignment: .leading, spacing: 12) {
                    readout
                    place(fasting: false)
                    place(fasting: true)
                    links
                    Text(state.caption)
                        .font(.emberText(12, relativeTo: .caption2))
                        .foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)
                }
                .frame(maxWidth: 560, alignment: .leading)
                .frame(maxWidth: .infinity)
                .padding(20)
                .padding(.bottom, safeBottom)
            }
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.paper)
    }

    private var banner: some View {
        let height = safeTop + 160
        let dark = colorScheme == .dark
        return ZStack(alignment: .top) {
            SkyWorldCanvas(size: CGSize(width: width, height: height), kind: .phone, headerY: safeTop,
                           readoutY: safeTop + 44, hillsTop: height - 92, grassY: height - 36,
                           trailY: height - 24, groundEnd: height + 48, sky: sky, dark: dark,
                           flat: contrast == .increased,
                           skyText: [CGRect(x: 0, y: 0, width: width, height: safeTop + 56)])
                .equatable()
            HomeHeader(color: Color(hex: sky.palette(dark: dark).text)) { actions.open(.settings) }
                // The name stops growing before it runs into the settings button.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .padding(.horizontal, 20)
                .frame(minHeight: 56)
                .padding(.top, safeTop)
        }
        .frame(height: height, alignment: .top)
        .clipped()
    }

    @ViewBuilder
    private var readout: some View {
        Text(state.eyebrow)
            .font(.emberPixel(11, relativeTo: .caption))
            .accessibilityHidden(true)
            .homeReadoutFade(state.isFasting)
        Text(state.numeral)
            .font(.emberDisplay(80, relativeTo: nil))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .accessibilityLabel(Text(state.spokenNumeral))
            .homeReadoutFade(state.isFasting)
        Text(state.sinceText)
            .font(.emberText(16, weight: .semibold))
            .fixedSize(horizontal: false, vertical: true)
            .homeReadoutFade(state.isFasting)
        if state.canEdit {
            HomeLink(title: String(localized: "Edit start time"), color: Theme.emberText) {
                actions.open(.backdate)
            }
        }
        if state.showsTimesLink {
            HomeLink(title: String(localized: "City and fasting times"), color: Theme.emberText) {
                actions.open(.religious)
            }
        }
        if let caution = state.caution {
            HomeCautionCard(caution: caution, showDetails: { actions.open(.rightNow) },
                            showWhenToStop: { actions.open(.whenToStop) })
        } else {
            StatusChip(chip: state.chip) { actions.open(.rightNow) }
            if let line = state.stageLine {
                Text(line)
                    .font(.emberText(14))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func place(fasting: Bool) -> some View {
        let current = state.isFasting == fasting
        let asks = !fasting && state.isLong
        let name = fasting ? String(localized: "Not eating") : String(localized: "I ate")
        let effect: String
        if current {
            effect = String(localized: "you are here")
        } else if asks {
            effect = String(localized: "tap: asks first")
        } else if fasting {
            effect = String(localized: "tap to start timer")
        } else if state.isDry {
            effect = String(localized: "tap if ate or drank")
        } else {
            effect = String(localized: "tap to stop timer")
        }
        let green = state.snapshot.settings.greenScreen
        let art = fasting ? state.station.frame(0, morph: state.morph) : SpriteData.soupPot[0]
        let hint = current ? ""
            : asks ? String(localized: "Asks you to confirm")
            : fasting ? String(localized: "Starts the timer") : String(localized: "Stops the timer")

        return Button {
            if !current { _ = actions.choose(fasting) }
        } label: {
            HStack(spacing: 12) {
                PixelGrid(rows: art, greenScreen: green)
                    .frame(width: 48, height: 48)
                    .padding(4)
                    .background(Theme.screen(green: green))
                VStack(alignment: .leading, spacing: 4) {
                    Text(name.localizedUppercase)
                        .font(.emberPixel(16, bold: true, relativeTo: .headline))
                    Text(effect)
                        .font(.emberText(14))
                        .foregroundStyle(asks && !current ? Theme.danger : Theme.muted)
                    if current {
                        Theme.ember.frame(width: 48, height: 4)
                    }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .background(Theme.card)
            .overlay(Rectangle().strokeBorder(current ? Theme.ember : Theme.ink, lineWidth: current ? 3 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(EmberPressStyle())
        .accessibilityLabel(Text(name))
        .accessibilityHint(Text(hint))
        .accessibilityAddTraits(current ? .isSelected : [])
    }

    @ViewBuilder
    private var links: some View {
        if undoVisible {
            HomeLink(title: String(localized: "Undo"), color: Theme.emberText, fill: true, action: actions.undo)
                .accessibilityHint(Text("Restores the start time"))
        } else if !state.isFasting {
            HomeLink(title: String(localized: "I stopped eating earlier"), color: Theme.emberText, fill: true) {
                actions.open(.backdate)
            }
        } else if state.isDry {
            HomeLink(title: String(localized: "Feeling unwell?"), color: Theme.emberText, fill: true) {
                actions.open(.unwell)
            }
        }
    }
}
