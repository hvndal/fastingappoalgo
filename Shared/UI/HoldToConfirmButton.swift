import SwiftUI
#if os(watchOS)
import WatchKit
#else
import UIKit
#endif

/// Press and hold for 1.2 seconds to confirm. A single or double tap does nothing; letting
/// go early or sliding more than 20pt off cancels. VoiceOver, Switch Control and Voice
/// Control users get one deliberate action.
struct HoldToConfirmButton: View {
    private let title: String
    private let accessibilityTitle: String
    private let duration: Double
    private let action: () -> Void

    /// The fill advances in this many pixel steps.
    private static let steps = 24

    @State private var step = 0
    @State private var size = CGSize.zero
    @State private var hold: Task<Void, Never>?
    /// Set once a press is used up, so it cannot start again until the finger lifts.
    @State private var spent = false
    /// True while the gesture is alive. It also falls back when the system takes the touch away.
    @GestureState private var pressing = false

    init(title: String, accessibilityTitle: String, duration: Double = 1.2, action: @escaping () -> Void) {
        self.title = title
        self.accessibilityTitle = accessibilityTitle
        self.duration = duration
        self.action = action
    }

    var body: some View {
        Text(title)
            .font(.emberPixel(16, bold: true, relativeTo: .headline))
            .multilineTextAlignment(.center)
            .foregroundStyle(Theme.onEmber)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Theme.ember
                        Theme.holdFill.frame(width: proxy.size.width * CGFloat(step) / CGFloat(Self.steps))
                    }
                    .onAppear { size = proxy.size }
                    .onChange(of: proxy.size) { _, new in size = new }
                }
            }
            .overlay(Rectangle().strokeBorder(Theme.onEmber, lineWidth: 3))
            .contentShape(Rectangle())
            .highPriorityGesture(
                DragGesture(minimumDistance: 0)
                    .updating($pressing) { _, down, _ in down = true }
                    .onChanged { value in
                        let inside = CGRect(origin: .zero, size: size).insetBy(dx: -20, dy: -20)
                            .contains(value.location)
                        if !inside {
                            cancel()
                            spent = true
                        } else if hold == nil && !spent {
                            begin()
                        }
                    }
                    .onEnded { _ in
                        cancel()
                        spent = false
                    })
            // A scroll or a sheet swipe can cancel the gesture without `onEnded`: the hold
            // must not run on by itself.
            .onChange(of: pressing) { _, down in
                guard !down else { return }
                cancel()
                spent = false
            }
            .onDisappear { cancel() }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(accessibilityTitle))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
    }

    private func begin() {
        hold = Task { @MainActor in
            for next in 1...Self.steps {
                try? await Task.sleep(for: .seconds(duration / Double(Self.steps)))
                if Task.isCancelled { return }
                step = next
                if next < Self.steps && next % (Self.steps / 4) == 0 { Self.haptic(done: false) }
            }
            spent = true
            hold = nil
            Self.haptic(done: true)
            action()
        }
    }

    /// A tick at each quarter of the hold, and a firmer one when it completes.
    @MainActor
    private static func haptic(done: Bool) {
        // The "Haptics" switch in settings (Haptics.enabledKey), on unless turned off.
        guard UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true else { return }
        #if os(watchOS)
        WKInterfaceDevice.current().play(done ? .stop : .click)
        #else
        UIImpactFeedbackGenerator(style: done ? .medium : .rigid).impactOccurred()
        #endif
    }

    private func cancel() {
        hold?.cancel()
        hold = nil
        step = 0
    }
}
