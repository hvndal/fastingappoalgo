import SwiftUI
import UIKit

/// The home control: one lever track with Ember as the knob. The soup pot end is "I ate" and
/// the fire end is "Not eating". Tap a place, or drag Ember to it.
struct PathSwitch: View {
    struct Model: Equatable {
        let isFasting: Bool
        let station: SpriteKind
        /// Progress of the fire toward the next stage's art.
        let morph: Double
        let face: Int
        /// "I ate" only opens a hold-to-confirm.
        let asks: Bool
        let isDry: Bool
        let greenScreen: Bool
    }

    let model: Model
    /// Drawing scale from the 358 x 282 design.
    let scale: CGFloat
    /// `true` is "Not eating". Returns false when nothing changed, for instance because a
    /// confirmation was opened instead.
    let choose: (Bool) -> Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The side the labels show. It follows the model once Ember has arrived.
    @State private var shown: Bool?
    /// Ember's left edge while dragging or sliding.
    @State private var emberX: CGFloat?
    @State private var bob = false
    @State private var hop = false
    @State private var slide: Task<Void, Never>?

    /// Press state: the other place being held down.
    @State private var pressed: Bool?
    @State private var tracking = false
    @State private var dragging = false
    @State private var strayed = false
    @State private var past = false
    @GestureState private var gestureActive = false

    private static let restEating: CGFloat = 50
    private static let restFasting: CGFloat = 236
    private static let midpoint: CGFloat = 143

    private static func rest(_ fasting: Bool) -> CGFloat { fasting ? restFasting : restEating }

    private var side: Bool { shown ?? model.isFasting }

    /// Dry and long fasts: nothing flickers, hops, bobs or dithers.
    private var calm: Bool { model.isDry || model.asks }

    var body: some View {
        ZStack(alignment: .topLeading) {
            lightPool
            track
            stations
            ember
            labels
        }
        .frame(width: HomeLayout.switchSize.width * scale, height: HomeLayout.switchSize.height * scale,
               alignment: .topLeading)
        .contentShape(Rectangle())
        .gesture(drag)
        .onAppear { shown = model.isFasting }
        .onDisappear { slide?.cancel() }
        .onChange(of: model.isFasting) { _, fasting in arrive(at: fasting) }
        .onChange(of: gestureActive) { _, active in
            // The system took the touch away: nothing is chosen.
            if !active && tracking { reset() }
        }
        .accessibilityRepresentation { representation }
    }

    // MARK: - Accessibility

    /// Exactly two elements, whatever is drawn.
    private var representation: some View {
        HStack(spacing: 14 * scale) {
            accessibilityPlace(String(localized: "I ate"), fasting: false,
                               hint: model.asks ? String(localized: "Asks you to confirm")
                                   : String(localized: "Stops the timer"))
            accessibilityPlace(String(localized: "Not eating"), fasting: true,
                               hint: String(localized: "Starts the timer"))
        }
    }

    private func accessibilityPlace(_ name: String, fasting: Bool, hint: String) -> some View {
        let current = model.isFasting == fasting
        return Button(name) {
            if !current { _ = choose(fasting) }
        }
        .frame(width: 172 * scale, height: HomeLayout.switchSize.height * scale)
        .accessibilityAddTraits(current ? .isSelected : [])
        .accessibilityHint(Text(current ? "" : hint))
    }

    // MARK: - Drawing

    private func rect(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect {
        CGRect(x: x * scale, y: y * scale, width: width * scale, height: height * scale)
    }

    /// The place that is lit up: the one held down, or where a drag is heading.
    private var lit: Bool? {
        dragging ? !side : pressed
    }

    private var lightPool: some View {
        Canvas { context, _ in
            guard let lit else { return }
            let left: CGFloat = lit ? 186 : 0
            let cells: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                (50, 6, 72, 12), (32, 18, 108, 18), (20, 36, 132, 72), (32, 108, 108, 18), (50, 126, 72, 12),
            ]
            context.fillCells(cells.map { rect(left + $0.0, $0.1, $0.2, $0.3) }, Theme.gold.opacity(0.22))
        }
    }

    private var track: some View {
        Canvas { context, _ in
            // The stepped pill, with its border drawn inside the edge.
            let outline: [(CGFloat, CGFloat)] = [
                (12, 0), (258, 0), (258, 6), (264, 6), (264, 12), (270, 12), (270, 68), (264, 68), (264, 74),
                (258, 74), (258, 80), (12, 80), (12, 74), (6, 74), (6, 68), (0, 68), (0, 12), (6, 12), (6, 6),
                (12, 6),
            ]
            var path = Path()
            path.addLines(outline.map { CGPoint(x: (44 + $0.0) * scale, y: (148 + $0.1) * scale) })
            path.closeSubpath()
            context.fill(path, with: .color(Theme.trackFill), style: FillStyle(antialiased: false))
            var inside = context
            inside.clip(to: path, style: FillStyle(antialiased: false))
            inside.stroke(path, with: .color(Theme.trackBorder), lineWidth: 6 * scale)

            drawSockets(context)
            if !dragging && emberX == nil {
                drawChevrons(context)
            } else if dragging {
                drawDragTrail(context)
            }
        }
    }

    private func socket(_ context: GraphicsContext, fasting: Bool, color: Color) {
        let centre: CGFloat = fasting ? 272 : 86
        let offsets: [(CGFloat, CGFloat)] = [(-12, -24), (6, -24), (-24, -12), (18, -12), (-24, 6), (18, 6),
                                             (-12, 18), (6, 18)]
        context.fillCells(offsets.map { rect(centre + $0.0, 188 + $0.1, 6, 6) }, color)
    }

    private func drawSockets(_ context: GraphicsContext) {
        if dragging {
            socket(context, fasting: side, color: Theme.trackBorder)
            socket(context, fasting: !side, color: Theme.gold)
            return
        }
        let other = !side
        let color: Color = pressed == other ? Theme.cream
            : (!other && model.asks) ? Theme.askRed : Theme.trackBorder
        socket(context, fasting: other, color: color)
    }

    /// Three arrows toward the empty end, brightest nearest to it.
    private func drawChevrons(_ context: GraphicsContext) {
        let right = !side
        for (index, x) in [CGFloat(161), 175, 189].enumerated() {
            let steps = right ? 2 - index : index
            let opacity = [1.0, 0.65, 0.35][steps]
            // Columns of the five 3pt rows of a left-pointing chevron.
            let columns: [CGFloat] = [6, 3, 0, 3, 6]
            let cells = columns.enumerated().map { row, column in
                rect(x + (right ? 6 - column : column), 171 + CGFloat(row) * 3, 3, 3)
            }
            context.fillCells(cells, Theme.cream.opacity(opacity))
        }
    }

    /// Ember's shadow and the few sparks left behind him.
    private func drawDragTrail(_ context: GraphicsContext) {
        guard let emberX else { return }
        context.fillCells([rect(emberX + 12, 212, 48, 6)], Color.black.opacity(0.45))
        let origin = Self.rest(side)
        let direction: CGFloat = origin > emberX ? 1 : -1
        let front = direction > 0 ? emberX + 68 : emberX
        let sparks: [(CGFloat, CGFloat, CGFloat)] = [(6, 184, 6), (20, 190, 4), (30, 186, 3), (42, 194, 3)]
        let cells = sparks.filter { $0.0 < abs(origin - emberX) }
            .map { rect(front + direction * $0.0, $0.1, $0.2, $0.2) }
        context.fillCells(cells, Theme.gold.opacity(0.8))
    }

    private var stations: some View {
        ZStack(alignment: .topLeading) {
            PixelSpriteView(kind: .soupPot, animated: !calm, greenScreen: model.greenScreen)
                .frame(width: 144 * scale, height: 144 * scale)
                .offset(x: 14 * scale, y: (pressed == false ? 3 : 0) * scale)
            PixelSpriteView(kind: model.station,
                            // The ketosis spark holds still.
                            animated: model.station != .ketosis && !calm,
                            greenScreen: model.greenScreen, morph: model.morph)
                .frame(width: 144 * scale, height: 144 * scale)
                // Only starting and stopping dither. Stage changes swap the art at once.
                .emberChangeover(model.isFasting, cell: 6 * scale, animated: !calm)
                .offset(x: 200 * scale, y: (pressed == true ? 3 : 0) * scale)
        }
        .accessibilityHidden(true)
    }

    private var emberPosition: CGPoint {
        let x = emberX ?? Self.rest(side)
        let y: CGFloat = dragging ? 134 : 146 - (bob ? 3 : 0) - (hop ? 3 : 0)
        return CGPoint(x: x, y: y)
    }

    private var ember: some View {
        PixelGrid(rows: SpriteData.buddy[model.face], greenScreen: model.greenScreen)
            .frame(width: 72 * scale, height: 72 * scale)
            .offset(x: emberPosition.x * scale, y: emberPosition.y * scale)
            // With Reduce Motion he cross-fades to the new place instead of sliding. The offset
            // is inside the identity, so the one fading out stays where it was.
            .id(reduceMotion ? side : false)
            .transition(.opacity)
    }

    // MARK: - Labels

    private struct Words {
        let name: Color
        let effect: String
        let effectColor: Color
        let underlined: Bool
    }

    private func words(fasting: Bool) -> Words {
        let current = side == fasting
        if dragging {
            return current
                ? Words(name: Theme.cream, effect: String(localized: "or slide back"),
                        effectColor: Theme.glassText, underlined: false)
                : Words(name: Theme.gold, effect: String(localized: "let go here"),
                        effectColor: Theme.cream, underlined: false)
        }
        if current {
            return Words(name: Theme.gold, effect: String(localized: "you are here"),
                         effectColor: Theme.gold, underlined: true)
        }
        if pressed == fasting {
            return Words(name: Theme.gold, effect: String(localized: "release to choose"),
                         effectColor: Theme.cream, underlined: false)
        }
        if !fasting && model.asks {
            return Words(name: Theme.cream, effect: String(localized: "tap: asks first"),
                         effectColor: Theme.askRed, underlined: false)
        }
        let effect = fasting ? String(localized: "tap to start timer")
            : model.isDry ? String(localized: "tap if ate or drank") : String(localized: "tap to stop timer")
        return Words(name: Theme.cream, effect: effect, effectColor: Theme.glassText, underlined: false)
    }

    private var labels: some View {
        ZStack(alignment: .topLeading) {
            label(String(localized: "I ATE"), words(fasting: false)).offset(x: 4 * scale, y: 228 * scale)
            label(String(localized: "NOT EATING"), words(fasting: true)).offset(x: 190 * scale, y: 228 * scale)
        }
        .accessibilityHidden(true)
    }

    private func label(_ name: String, _ words: Words) -> some View {
        VStack(spacing: 2 * scale) {
            Text(name)
                .font(.emberPixel(16 * scale, bold: true, relativeTo: .caption))
                .foregroundStyle(words.name)
                .frame(height: 20 * scale)
            Text(words.effect)
                .font(.emberText(12 * scale, relativeTo: .caption))
                .foregroundStyle(words.effectColor)
                .frame(height: 18 * scale)
            Theme.ember
                .frame(width: 48 * scale, height: 4 * scale)
                .padding(.top, 1 * scale)
                .opacity(words.underlined ? 1 : 0)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(width: 164 * scale)
    }

    // MARK: - Gestures

    /// Which place a point is in: the pot column, the fire column, or the gap between.
    private func column(_ point: CGPoint) -> Bool? {
        if point.x < 172 { return false }
        if point.x >= 186 { return true }
        return nil
    }

    private func isPast(_ x: CGFloat, toward fasting: Bool) -> Bool {
        fasting ? x > Self.midpoint : x < Self.midpoint
    }

    /// Ember's left edge for a finger at `x`.
    private func knob(_ x: CGFloat) -> CGFloat {
        min(max(x - 36, Self.restEating), Self.restFasting)
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .updating($gestureActive) { _, active, _ in active = true }
            .onChanged { changed($0) }
            .onEnded { ended($0) }
    }

    private func changed(_ value: DragGesture.Value) {
        if !tracking {
            tracking = true
            if Haptics.enabled { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
            let start = CGPoint(x: value.startLocation.x / scale, y: value.startLocation.y / scale)
            if let place = column(start), place != side { pressed = place }
        }
        guard !strayed else { return }
        let across = value.translation.width / scale, down = value.translation.height / scale
        if abs(down) > 80 {
            strayed = true
            pressed = nil
            if dragging { springBack() }
            return
        }
        guard dragging || (across * across + down * down).squareRoot() >= 10 else { return }
        slide?.cancel()
        dragging = true
        pressed = nil
        bob = false
        let x = knob(value.location.x / scale)
        emberX = x
        let isNowPast = isPast(x, toward: !side)
        if isNowPast != past {
            past = isNowPast
            if Haptics.enabled { UISelectionFeedbackGenerator().selectionChanged() }
        }
    }

    private func ended(_ value: DragGesture.Value) {
        defer { reset() }
        guard !strayed else { return }
        if dragging {
            let target = !side
            let here = knob(value.location.x / scale)
            let predicted = knob((value.location.x
                                  + value.predictedEndTranslation.width - value.translation.width) / scale)
            guard isPast(here, toward: target) || isPast(predicted, toward: target) else {
                springBack()
                return
            }
            dragging = false
            // Ember waits where he was let go, then slides on from there.
            emberX = here
            if !choose(target) { springBack(haptic: false) }
        } else {
            let start = CGPoint(x: value.startLocation.x / scale, y: value.startLocation.y / scale)
            let end = CGPoint(x: value.location.x / scale, y: value.location.y / scale)
            guard let place = column(start), column(end) == place else { return }
            if place == side {
                hopOnce()
            } else {
                _ = choose(place)
            }
        }
    }

    private func reset() {
        if dragging && !strayed { springBack() }
        tracking = false
        dragging = false
        strayed = false
        past = false
        pressed = nil
    }

    // MARK: - Motion

    private func springBack(haptic: Bool = true) {
        if haptic && Haptics.enabled { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
        dragging = false
        if reduceMotion {
            emberX = nil
        } else {
            withAnimation(EmberMotion.settle) { emberX = nil }
        }
    }

    private func hopOnce() {
        guard !reduceMotion, !calm else { return }
        Task { @MainActor in
            hop = true
            try? await Task.sleep(for: .milliseconds(120))
            hop = false
        }
    }

    /// Ember slides along the track in six steps, then the labels swap.
    private func arrive(at fasting: Bool) {
        slide?.cancel()
        guard !reduceMotion else {
            withAnimation(EmberMotion.fading) {
                bob = false
                emberX = nil
                shown = fasting
            }
            return
        }
        let from = emberX ?? Self.rest(side)
        let to = Self.rest(fasting)
        emberX = from
        slide = Task { @MainActor in
            for step in 1...EmberMotion.walkSteps {
                try? await Task.sleep(for: EmberMotion.walkStep)
                if Task.isCancelled { return }
                emberX = from + ((to - from) * CGFloat(step) / CGFloat(EmberMotion.walkSteps) / 3).rounded() * 3
                bob = step % 2 == 1 && !calm
            }
            bob = false
            emberX = nil
            shown = fasting
        }
    }
}
