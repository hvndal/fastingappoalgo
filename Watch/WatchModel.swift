import SwiftUI
import WatchKit

/// What the watch is showing over the home screen, and the actions behind it. Starting and
/// ending go through FastController, so the 24 hour rule is the same as on the iPhone.
@MainActor
final class WatchModel: ObservableObject {
    enum Screen: Identifiable, Equatable {
        /// The safety notes, before the first start.
        case safety(thenBackdate: Bool)
        case started
        case ended(FastController.EndedFast)
        case refeed
        case confirmEnd
        case confirmChange(Date)
        case earlyEnd
        case backdate
        case electrolytes
        case stop
        case unwell

        var id: String {
            switch self {
            case .safety: return "safety"
            case .started: return "started"
            case .ended: return "ended"
            case .refeed: return "refeed"
            case .confirmEnd: return "confirmEnd"
            case .confirmChange: return "confirmChange"
            case .earlyEnd: return "earlyEnd"
            case .backdate: return "backdate"
            case .electrolytes: return "electrolytes"
            case .stop: return "stop"
            case .unwell: return "unwell"
            }
        }
    }

    @Published var screen: Screen?
    /// Bumped whenever the store may have changed, so views read it again.
    @Published private(set) var revision = 0

    private let store = SharedStore.shared
    private var observer: NSObjectProtocol?
    /// Prompts already shown for the running fast. Only the latest of each is kept.
    private let prompts = UserDefaults.standard

    init() {
        observer = NotificationCenter.default.addObserver(forName: WatchSync.didApply,
                                                          object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.reload() }
        }
    }

    func snapshot() -> EmberSnapshot { .current() }

    func reload() {
        revision += 1
        let snapshot = snapshot()
        // The iPhone may have ended the fast a screen here is asking about.
        switch screen {
        case .confirmEnd, .earlyEnd, .stop, .unwell:
            if !snapshot.isFasting { screen = nil }
        case .electrolytes:
            // A dry window may have opened since the tip came up.
            if !snapshot.isFasting || !snapshot.allowsDrinkPrompts { screen = nil }
        case .refeed:
            if !snapshot.allowsDrinkPrompts { screen = nil }
        default:
            break
        }
        checkPrompts()
    }

    private func play(_ haptic: WKHapticType) {
        guard EmberMotion.hapticsEnabled else { return }
        WKInterfaceDevice.current().play(haptic)
    }

    // MARK: - The two places

    /// "Not eating".
    func tapNotEating() {
        guard !snapshot().isFasting else {
            play(.click)
            return
        }
        guard store.safetyAcknowledged else {
            screen = .safety(thenBackdate: false)
            return
        }
        start()
    }

    /// "I ate". A fast of 24 hours or more only opens the hold-to-confirm.
    func tapAte() {
        let snapshot = snapshot()
        guard snapshot.isFasting else {
            play(.click)
            return
        }
        if snapshot.requiresEndConfirmation {
            screen = .confirmEnd
        } else if snapshot.isDry && snapshot.religious?.current != nil {
            screen = .earlyEnd
        } else {
            end()
        }
    }

    // MARK: - Actions

    func acknowledgeSafety(thenBackdate: Bool) {
        store.safetyAcknowledged = true
        if thenBackdate {
            screen = .backdate
        } else {
            screen = nil
            start()
        }
    }

    private func start() {
        Task {
            await FastController.start()
            play(.start)
            screen = .started
            revision += 1
        }
    }

    /// Ends at once, unless the shared guard says the fast is too long for one tap.
    func end() {
        Task {
            switch await FastController.end() {
            case .ended(let ended):
                play(.stop)
                showAfterEnding(ended)
            case .needsConfirmation:
                screen = .confirmEnd
            case .notFasting:
                screen = nil
            }
            revision += 1
        }
    }

    /// Only from a completed hold.
    func confirmEnd() {
        Task {
            if case .ended(let ended) = await FastController.endAfterConfirmation() {
                showAfterEnding(ended)
            } else {
                screen = nil
            }
            revision += 1
        }
    }

    private func showAfterEnding(_ ended: FastController.EndedFast) {
        // No food or broth suggestion while a dry window is still open.
        if ReminderPlan.needsRefeedNote(elapsedHours: ended.elapsedHours) && snapshot().allowsDrinkPrompts {
            screen = .refeed
        } else if !EndGuard.requiresConfirmation(elapsedHours: ended.elapsedHours) {
            screen = .ended(ended)
        } else {
            screen = nil
        }
    }

    /// Takes back a fast that was only just started.
    func undoStart() {
        screen = nil
        Task {
            await FastController.end()
            revision += 1
        }
    }

    func undoEnd(_ ended: FastController.EndedFast) {
        screen = nil
        Task {
            await FastController.undo(ended)
            revision += 1
        }
    }

    func showBackdate() {
        screen = store.safetyAcknowledged ? .backdate : .safety(thenBackdate: true)
    }

    func backdate(to date: Date) {
        Task {
            if case .needsConfirmation = await FastController.start(at: date) {
                screen = .confirmChange(date)
            } else {
                screen = nil
            }
            revision += 1
        }
    }

    /// Only from a completed hold.
    func confirmChange(to date: Date) {
        screen = nil
        Task {
            await FastController.startAfterConfirmation(at: date)
            revision += 1
        }
    }

    // MARK: - Prompts

    /// The stop warning, or the salt tip, once each for the running fast.
    func checkPrompts() {
        let snapshot = snapshot()
        guard screen == nil, let start = snapshot.start else { return }
        let fast = Int(start.timeIntervalSince1970 / 60)
        if snapshot.warning != nil {
            showOnce(.stop, key: "stopShown", mark: "\(fast)")
        } else if let hour = electrolyteHour(snapshot) {
            showOnce(.electrolytes, key: "saltShown", mark: "\(fast):\(hour)")
        }
    }

    private func showOnce(_ prompt: Screen, key: String, mark: String) {
        guard prompts.string(forKey: key) != mark else { return }
        prompts.set(mark, forKey: key)
        screen = prompt
    }

    /// The latest salt ping this fast has passed. Never in a dry fast or a dry window.
    private func electrolyteHour(_ snapshot: EmberSnapshot) -> Int? {
        guard snapshot.settings.electrolytes, snapshot.allowsDrinkPrompts, !snapshot.isDry,
              !snapshot.preset.isInfoOnly else { return nil }
        let hours = store.isUnlocked ? snapshot.settings.electrolyteHours : ReminderOptions.defaultElectrolyteHours
        return hours.filter { Double($0) <= snapshot.elapsedHours }.max()
    }
}
