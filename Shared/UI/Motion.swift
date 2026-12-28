import SwiftUI

/// Shared motion values and helpers. The rules they serve are in design/motion-spec.md.
///
/// The app's one motion idea is the dithered change-over: 8 x 8 ordered cells swap in the same
/// fixed order the stage art morphs in (`Morph.threshold`). With Reduce Motion it is a fade.
enum EmberMotion {
    /// Release of a pressed key. The press itself is immediate.
    static let press: Double = 0.12
    /// Something leaving.
    static let exit: Double = 0.16
    /// Every fade, including what replaces movement under Reduce Motion.
    static let fade: Double = 0.2
    /// Something arriving or moving a short way.
    static let move: Double = 0.24
    /// A pixel change-over.
    static let changeover: Double = 0.3

    /// Ember's stepped walk: this many steps, this long each.
    static let walkSteps = 6
    static let walkStep = Duration.milliseconds(58)
    /// How far a key sinks while pressed.
    static let pressDepth: CGFloat = 2

    static var fading: Animation { .easeInOut(duration: fade) }
    static var entering: Animation { .timingCurve(0.2, 0.8, 0.2, 1, duration: move) }
    static var leaving: Animation { .easeIn(duration: exit) }
    /// Settling back after a drag. No bounce.
    static var settle: Animation { .spring(duration: changeover, bounce: 0) }
    /// Linear, so the cells swap at an even rate.
    static var changing: Animation { .linear(duration: changeover) }

    /// `animation`, or a plain fade with Reduce Motion. A fade animation still moves whatever
    /// changes position, so give moving views a new identity and `emberTransition` as well.
    static func animation(_ animation: Animation, reduceMotion: Bool) -> Animation {
        reduceMotion ? fading : animation
    }

    /// `transition`, or a fade with Reduce Motion.
    static func transition(_ transition: AnyTransition, reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : transition
    }

    /// The "Haptics" switch in settings, on unless turned off. The watch has its own defaults,
    /// which the iPhone's switch does not reach.
    static var hapticsEnabled: Bool {
        UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true
    }
}

/// The cells of a change-over that are showing at `progress`, from none (0) to all (1).
/// `inverted` gives the cells the other side has not taken yet, so an old and a new picture
/// never share a cell.
struct EmberDitherShape: Shape {
    var progress: Double
    var cell: CGFloat = 8
    var inverted = false

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        // At rest nothing is clipped, even what draws a little outside its frame.
        if progress >= 1 { return Path(rect.insetBy(dx: -64, dy: -64)) }
        var path = Path()
        guard progress > 0, cell > 0, rect.width > 0, rect.height > 0 else { return path }
        for row in 0..<Int((rect.height / cell).rounded(.up)) {
            for column in 0..<Int((rect.width / cell).rounded(.up)) {
                let threshold = Morph.threshold(x: column, y: row)
                guard inverted ? threshold >= 1 - progress : threshold < progress else { continue }
                path.addRect(CGRect(x: rect.minX + CGFloat(column) * cell,
                                    y: rect.minY + CGFloat(row) * cell, width: cell, height: cell))
            }
        }
        return path
    }
}

private struct EmberDitherMask: ViewModifier {
    let progress: Double
    let cell: CGFloat
    let inverted: Bool

    func body(content: Content) -> some View {
        content.mask {
            EmberDitherShape(progress: progress, cell: cell, inverted: inverted)
                .fill(Color.black, style: FillStyle(antialiased: false))
        }
    }
}

extension AnyTransition {
    /// The pixel change-over. `cell` is one art pixel: the drawn size of a 24 pixel sprite / 24.
    /// Not for widgets or Live Activities, which only run the system's transitions.
    static func emberDither(cell: CGFloat = 8) -> AnyTransition {
        func side(inverted: Bool) -> AnyTransition {
            .modifier(active: EmberDitherMask(progress: 0, cell: cell, inverted: inverted),
                      identity: EmberDitherMask(progress: 1, cell: cell, inverted: inverted))
        }
        return .asymmetric(insertion: side(inverted: false), removal: side(inverted: true))
    }
}

private struct EmberAnimationModifier<Value: Equatable>: ViewModifier {
    let animation: Animation
    let value: Value
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.animation(EmberMotion.animation(animation, reduceMotion: reduceMotion), value: value)
    }
}

private struct EmberTransitionModifier: ViewModifier {
    let transition: AnyTransition
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.transition(EmberMotion.transition(transition, reduceMotion: reduceMotion))
    }
}

private struct EmberChangeoverModifier<Value: Hashable>: ViewModifier {
    let value: Value
    let cell: CGFloat
    let animated: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isLuminanceReduced) private var dimmed

    func body(content: Content) -> some View {
        let runs = animated && !dimmed
        let transition: AnyTransition = !runs ? .identity
            : reduceMotion ? .opacity : .emberDither(cell: cell)
        let animation: Animation? = !runs ? nil
            : reduceMotion ? EmberMotion.fading : EmberMotion.changing
        ZStack {
            content
                .id(value)
                .transition(transition)
        }
        .animation(animation, value: value)
    }
}

extension View {
    /// `.animation(_:value:)` that becomes a fade with Reduce Motion.
    func emberAnimation<Value: Equatable>(_ animation: Animation = EmberMotion.entering,
                                          value: Value) -> some View {
        modifier(EmberAnimationModifier(animation: animation, value: value))
    }

    /// `.transition(_:)` that becomes a fade with Reduce Motion.
    func emberTransition(_ transition: AnyTransition = .opacity) -> some View {
        modifier(EmberTransitionModifier(transition: transition))
    }

    /// Dithers from the old content to the new when `value` changes. Pass `animated: false`
    /// for warnings, long fasts and dry fasts, which change at once. Apply before `offset`.
    func emberChangeover<Value: Hashable>(_ value: Value, cell: CGFloat = 8,
                                          animated: Bool = true) -> some View {
        modifier(EmberChangeoverModifier(value: value, cell: cell, animated: animated))
    }
}

/// Press feedback for cards and chips that draw themselves: they sink like the pixel keys, at
/// once on the way down. With Reduce Motion they dim instead.
struct EmberPressStyle: ButtonStyle {
    var depth: CGFloat = EmberMotion.pressDepth

    func makeBody(configuration: Configuration) -> some View {
        Chrome(configuration: configuration, depth: depth)
    }

    /// A view, so it can read the environment.
    private struct Chrome: View {
        let configuration: Configuration
        let depth: CGFloat
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let pressed = configuration.isPressed
            configuration.label
                .offset(y: pressed && !reduceMotion ? depth : 0)
                .opacity(pressed && reduceMotion ? 0.7 : 1)
                .animation(pressed ? nil : .easeOut(duration: reduceMotion ? EmberMotion.fade : EmberMotion.press),
                           value: pressed)
        }
    }
}
