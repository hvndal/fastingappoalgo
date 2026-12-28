import SwiftUI

/// The home screen: Home v2 on the watch. The scene fills the display; scrolling, with a finger
/// or the Digital Crown, reaches the links and notes. Scrolling never starts or ends a fast.
struct HomeView: View {
    @EnvironmentObject private var model: WatchModel
    @Environment(\.isLuminanceReduced) private var dimmed

    var body: some View {
        TimelineView(.everyMinute) { _ in
            // Reading the revision redraws after a change; the clock is read fresh so a tap
            // shows at once.
            let _ = model.revision
            let snapshot = model.snapshot()
            if dimmed {
                AlwaysOnView(snapshot: snapshot)
            } else {
                GeometryReader { proxy in
                    ScrollView {
                        VStack(spacing: 0) {
                            SceneView(snapshot: snapshot, size: proxy.size)
                            NotesView(snapshot: snapshot)
                        }
                    }
                }
                .background(Theme.earth)
                .ignoresSafeArea()
            }
        }
        .sheet(item: $model.screen) { screen in
            ScreenView(screen: screen)
        }
        .task { model.checkPrompts() }
    }
}

/// Drawn on the 208 by 248 design grid and scaled to the display.
private struct SceneView: View {
    let snapshot: EmberSnapshot
    let size: CGSize

    @EnvironmentObject private var model: WatchModel

    private var scale: CGFloat { max(0.5, min(size.width / 208, size.height / 248)) }

    /// Dry fasts, long fasts and warnings: nothing flickers or dithers.
    private var calm: Bool {
        snapshot.isDry || snapshot.requiresEndConfirmation || snapshot.warning != nil
    }

    var body: some View {
        let s = scale
        let place = snapshot.religiousSettings.place
        let sky = SkyPhase.phase(at: snapshot.now, place: place?.coordinate,
                                 timeZone: snapshot.placeTimeZone).forScreenshots
        let palette = sky.palette(dark: true)
        let ink = Color(hex: palette.text)

        ZStack(alignment: .top) {
            Color(hex: palette.sky[0])
            VStack(spacing: 0) {
                Color.clear.frame(height: 126 * s)
                Color(hex: palette.grass).frame(height: 6 * s)
                Theme.earth
            }
            .accessibilityHidden(true)

            ZStack(alignment: .topLeading) {
                if sky == .night || sky == .sunset {
                    StarsView(scale: s)
                }
                readout(s: s, ink: ink)
                TrackView(scale: s, fasting: snapshot.isFasting,
                          socketColor: snapshot.requiresEndConfirmation ? Theme.askRed : Theme.trackBorder)
                places(s: s)
                EmberMarker(snapshot: snapshot, scale: s)
                caption(s: s)
            }
            .frame(width: 208 * s, height: 248 * s, alignment: .topLeading)
        }
        .frame(width: size.width, height: max(size.height, 248 * s))
        .clipped()
    }

    @ViewBuilder
    private func readout(s: CGFloat, ink: Color) -> some View {
        let label = snapshot.watchLabel
        // A little lower and smaller than drawn, to clear the system clock.
        Text(snapshot.watchNumber)
            .font(.emberDisplay(44 * s, relativeTo: nil))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(ink)
            .placed(x: 24, y: 20, width: 160, height: 44, scale: s)
            .accessibilityLabel(Text(snapshot.watchNumberSpoken))
        HStack(spacing: 6 * s) {
            if let swatch = label.swatch {
                Rectangle().fill(swatch).frame(width: 8 * s, height: 8 * s)
                    .accessibilityHidden(true)
            }
            Text(label.text)
                .font(.emberPixel(max(11, 11 * s), relativeTo: nil))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(ink)
        }
        .placed(x: 4, y: 66, width: 200, height: 14, scale: s)
    }

    /// What a tap on "I ate" would do.
    private var ateEffect: String {
        if !snapshot.isFasting { return String(localized: "you are here") }
        if snapshot.requiresEndConfirmation { return String(localized: "tap: asks first") }
        if snapshot.isDry { return String(localized: "if ate or drank") }
        return String(localized: "tap: stops")
    }

    @ViewBuilder
    private func places(s: CGFloat) -> some View {
        let fasting = snapshot.isFasting
        let asks = snapshot.requiresEndConfirmation
        let green = snapshot.settings.greenScreen

        PlaceButton(
            name: String(localized: "I ATE"),
            effect: ateEffect,
            current: !fasting, asks: asks, scale: s,
            spoken: String(localized: "I ate"),
            hint: asks ? String(localized: "Asks you to confirm") : String(localized: "Stops the timer"),
            action: { model.tapAte() }
        ) {
            PixelSpriteView(kind: .soupPot, animated: !calm, greenScreen: green)
        }
        .placed(x: 4, y: 86, width: 98, height: 112, scale: s)

        PlaceButton(
            name: String(localized: "NOT EATING"),
            effect: fasting ? String(localized: "you are here") : String(localized: "tap: starts"),
            current: fasting, asks: false, scale: s,
            spoken: String(localized: "Not eating"),
            hint: String(localized: "Starts the timer"),
            action: { model.tapNotEating() }
        ) {
            station(green: green)
                // Only starting and stopping dither; a new stage does not.
                .emberChangeover(snapshot.isFasting, cell: 2 * s, animated: !calm)
        }
        .placed(x: 106, y: 86, width: 98, height: 112, scale: s)
    }

    @ViewBuilder
    private func station(green: Bool) -> some View {
        if snapshot.showsCandles {
            FramesView(frames: SpriteData.twoCandles, animated: !calm, greenScreen: green)
        } else {
            let kind = snapshot.stationKind
            // The ketosis spark is held still.
            PixelSpriteView(kind: kind, animated: !calm && kind != .ketosis, greenScreen: green,
                            morph: snapshot.isFasting ? snapshot.stationMorph : 0)
        }
    }

    private func caption(s: CGFloat) -> some View {
        let text = snapshot.religious != nil && snapshot.isDry
            ? String(localized: "Times are estimates. Confirm locally.\nNot medical advice.")
            : String(localized: "Estimated from time only.\nNot medical advice.")
        return Text(text)
            .font(.emberText(max(11, 11 * s), weight: .medium, relativeTo: nil))
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.8)
            .foregroundStyle(Theme.glassText)
            .placed(x: 8, y: 206, width: 192, height: 32, scale: s)
    }
}

private extension View {
    /// A frame given in design points from the top left of the scene.
    func placed(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, scale: CGFloat) -> some View {
        frame(width: width * scale, height: height * scale)
            .offset(x: x * scale, y: y * scale)
    }
}

/// One of the two tap columns: an object standing on the ground with its name and effect.
private struct PlaceButton<Object: View>: View {
    let name: String
    let effect: String
    let current: Bool
    let asks: Bool
    let scale: CGFloat
    let spoken: String
    let hint: String
    let action: () -> Void
    @ViewBuilder let object: Object

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Color.clear.frame(height: 4 * scale)
                object
                    .frame(width: 48 * scale, height: 48 * scale)
                Color.clear.frame(height: 30 * scale)
                Text(name)
                    .font(.emberPixel(max(11, 11 * scale), relativeTo: nil))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(current ? Theme.gold : Theme.cream)
                    .frame(height: 16 * scale)
                Text(effect)
                    .font(.emberText(max(11, 11 * scale), weight: .medium, relativeTo: nil))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(current ? Theme.gold : asks ? Theme.askRed : Theme.glassText)
                    .frame(height: 14 * scale)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlaceButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(spoken))
        .accessibilityHint(Text(hint))
        .accessibilityAddTraits(current ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, action)
    }
}

private struct PlaceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .offset(y: configuration.isPressed ? 3 : 0)
            .background {
                if configuration.isPressed {
                    RoundedRectangle(cornerRadius: 14).fill(Theme.gold.opacity(0.22))
                }
            }
    }
}

/// A rectangle whose corners step in once.
private struct SteppedRectangle: Shape {
    let step: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addLines([
            CGPoint(x: rect.minX + step, y: rect.minY),
            CGPoint(x: rect.maxX - step, y: rect.minY),
            CGPoint(x: rect.maxX - step, y: rect.minY + step),
            CGPoint(x: rect.maxX, y: rect.minY + step),
            CGPoint(x: rect.maxX, y: rect.maxY - step),
            CGPoint(x: rect.maxX - step, y: rect.maxY - step),
            CGPoint(x: rect.maxX - step, y: rect.maxY),
            CGPoint(x: rect.minX + step, y: rect.maxY),
            CGPoint(x: rect.minX + step, y: rect.maxY - step),
            CGPoint(x: rect.minX, y: rect.maxY - step),
            CGPoint(x: rect.minX, y: rect.minY + step),
            CGPoint(x: rect.minX + step, y: rect.minY + step),
        ])
        path.closeSubpath()
        return path
    }
}

/// The one track across both places, with a dashed socket at the end Ember is not on.
private struct TrackView: View {
    let scale: CGFloat
    let fasting: Bool
    let socketColor: Color

    /// Offsets of the 4pt squares inside the 26 by 18 socket.
    private static let dashes: [CGPoint] = [
        CGPoint(x: 6, y: 0), CGPoint(x: 16, y: 0), CGPoint(x: 0, y: 7),
        CGPoint(x: 22, y: 7), CGPoint(x: 6, y: 14), CGPoint(x: 16, y: 14),
    ]

    var body: some View {
        let shape = SteppedRectangle(step: 4 * scale)
        shape.fill(Theme.trackFill)
            // Half of the stroke is clipped away, leaving a 2pt inner border.
            .overlay(shape.stroke(Theme.trackBorder, lineWidth: 4 * scale).clipShape(shape))
            .placed(x: 22, y: 138, width: 164, height: 26, scale: scale)
            .accessibilityHidden(true)
        ForEach(Self.dashes.indices, id: \.self) { index in
            Rectangle()
                .fill(socketColor)
                .placed(x: (fasting ? 40 : 142) + Self.dashes[index].x, y: 142 + Self.dashes[index].y,
                        width: 4, height: 4, scale: scale)
                .accessibilityHidden(true)
        }
    }
}

/// Ember stands at the current place, and walks across in six steps when it changes.
private struct EmberMarker: View {
    let snapshot: EmberSnapshot
    let scale: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var x: CGFloat?
    @State private var walk: Task<Void, Never>?

    private var target: CGFloat { snapshot.isFasting ? 143 : 41 }

    var body: some View {
        let position = x ?? target
        ZStack(alignment: .topLeading) {
            PixelGrid(rows: SpriteData.buddy[snapshot.emberFace], greenScreen: snapshot.settings.greenScreen)
                .placed(x: position, y: 139, width: 24, height: 24, scale: scale)
                // With Reduce Motion each place is a new view, so Ember fades instead of sliding.
                .id(reduceMotion ? position : 0)
                .transition(.opacity)
        }
        .allowsHitTesting(false)
        .onAppear { x = target }
        .onChange(of: target) { old, new in move(from: old, to: new) }
    }

    private func move(from: CGFloat, to: CGFloat) {
        walk?.cancel()
        guard !reduceMotion else {
            withAnimation(EmberMotion.fading) { x = to }
            return
        }
        // From wherever Ember is, so a change mid-walk turns round without a jump.
        let start = x ?? from
        walk = Task { @MainActor in
            for step in 1...EmberMotion.walkSteps {
                x = start + (to - start) * CGFloat(step) / CGFloat(EmberMotion.walkSteps)
                try? await Task.sleep(for: EmberMotion.walkStep)
                if Task.isCancelled { return }
            }
        }
    }
}

private struct StarsView: View {
    let scale: CGFloat

    private static let stars: [CGRect] = [
        CGRect(x: 24, y: 48, width: 3, height: 3), CGRect(x: 180, y: 60, width: 3, height: 3),
        CGRect(x: 192, y: 46, width: 6, height: 6), CGRect(x: 40, y: 22, width: 3, height: 3),
        CGRect(x: 14, y: 82, width: 3, height: 3),
    ]

    var body: some View {
        ForEach(Self.stars.indices, id: \.self) { index in
            let star = Self.stars[index]
            Rectangle()
                .fill(Theme.cream)
                .placed(x: star.minX, y: star.minY, width: star.width, height: star.height, scale: scale)
                .accessibilityHidden(true)
        }
    }
}

/// Two-frame art that has no SpriteKind of its own.
struct FramesView: View {
    let frames: [[String]]
    var animated = true
    var greenScreen = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isLuminanceReduced) private var dimmed

    var body: some View {
        if !animated || dimmed || reduceMotion || frames.count < 2 {
            PixelGrid(rows: frames[0], greenScreen: greenScreen)
        } else {
            TimelineView(.periodic(from: .now, by: 0.45)) { timeline in
                let index = Int(timeline.date.timeIntervalSinceReferenceDate / 0.45) % frames.count
                PixelGrid(rows: frames[index], greenScreen: greenScreen)
            }
        }
    }
}

/// Always-On: black, an outline sprite, the time and the stage, and nothing else.
private struct AlwaysOnView: View {
    let snapshot: EmberSnapshot

    var body: some View {
        let hours = Int(snapshot.elapsedHours)
        VStack(spacing: 4) {
            PixelGrid(rows: snapshot.stationRows, outline: true)
                .frame(maxWidth: 96, maxHeight: 96)
            Text(snapshot.isFasting ? String(localized: "\(hours)h") : String(localized: "Eating"))
                .font(.emberDisplay(40, relativeTo: nil))
            Text(snapshot.isFasting ? snapshot.title : String(localized: "NOT FASTING"))
                .font(.emberPixel(11, relativeTo: nil))
            Text("Estimate")
                .font(.emberText(11, relativeTo: nil))
        }
        .foregroundStyle(.white.opacity(0.7))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
    }
}
