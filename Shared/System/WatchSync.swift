import Foundation
import WatchConnectivity
#if os(iOS)
import UIKit
#endif

/// The one key in the dictionaries sent between the two devices.
private let payloadKey = "ember"

/// Keeps the current fast the same on the iPhone and the watch. Only the current state travels,
/// straight between the two devices: no server and no history.
///
/// The fast itself goes both ways, newest change first. Style, city, windows, settings and the
/// unlock only go from the iPhone to the watch. It notices local changes by itself, so no caller
/// has to tell it anything beyond `activate()`.
@MainActor
final class WatchSync: NSObject {
    static let shared = WatchSync()

    /// Posted on the main thread after state from the other device was applied, so screens that
    /// keep their own copy of the store can read it again.
    static let didApply = Notification.Name("EmberWatchSyncDidApply")

    /// What either device can change.
    private struct Fast: Codable, Equatable {
        var start: Date?
        var heavyCarbs: Bool
        var religiousEndedAt: Date?

        static let none = Fast(start: nil, heavyCarbs: false, religiousEndedAt: nil)
    }

    /// What only the iPhone changes.
    private struct Preferences: Codable, Equatable {
        var mode: String
        var settings: EmberSettings
        var religious: ReligiousSettings
        var religiousSince: Date?
        var unlocked: Bool
    }

    private struct Payload: Codable {
        var fast: Fast
        /// When the fast last changed, on whichever device changed it.
        var changedAt: Date
        /// Start of the last fast of 24 hours or more that a user confirmed ending.
        var confirmedLongStart: Date?
        var safetyAcknowledged: Bool
        var preferences: Preferences?
    }

    private enum Key {
        static let fast = "watchSync.fast"
        static let changedAt = "watchSync.changedAt"
        static let confirmedLongStart = "watchSync.confirmedLongStart"
    }

    private let defaults = UserDefaults(suiteName: SharedStore.appGroupID) ?? .standard
    private var observers: [NSObjectProtocol] = []
    private var lastSent: Data?
    private var isApplying = false
    private var applying: Task<Void, Never>?
    private var pending: Task<Void, Never>?

    /// Call once at every launch, including launches in the background.
    func activate() {
        guard WCSession.isSupported(), observers.isEmpty else { return }
        noteLocalChange()
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: UserDefaults.didChangeNotification,
                                            object: nil, queue: nil) { [weak self] _ in
            Task { @MainActor in self?.scheduleSync() }
        })
        #if os(iOS)
        // Catches a change made by another process while the app was away.
        observers.append(center.addObserver(forName: UIApplication.didBecomeActiveNotification,
                                            object: nil, queue: nil) { [weak self] _ in
            Task { @MainActor in self?.scheduleSync() }
        })
        #endif
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// A start or end writes several values in a row, so look once they have all landed.
    private func scheduleSync() {
        guard pending == nil else { return }
        pending = Task {
            try? await Task.sleep(for: .milliseconds(200))
            pending = nil
            sync()
        }
    }

    private func sync() {
        guard !isApplying else { return }
        noteLocalChange()
        send()
    }

    // MARK: - Local state

    private var knownFast: Fast? {
        get { defaults.data(forKey: Key.fast).flatMap { try? JSONDecoder().decode(Fast.self, from: $0) } }
        set { defaults.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: Key.fast) }
    }

    private var changedAt: Date {
        get { defaults.object(forKey: Key.changedAt) as? Date ?? .distantPast }
        set { defaults.set(newValue, forKey: Key.changedAt) }
    }

    private var confirmedLongStart: Date? {
        get { defaults.object(forKey: Key.confirmedLongStart) as? Date }
        set { defaults.set(newValue, forKey: Key.confirmedLongStart) }
    }

    private func localFast() -> Fast {
        let store = SharedStore.shared
        return Fast(start: store.startTime, heavyCarbs: store.lastMealHeavyCarbs,
                    religiousEndedAt: store.religiousEndedAt)
    }

    private func snapshot(of fast: Fast, at date: Date, preferences: Preferences? = nil) -> EmberSnapshot {
        let store = SharedStore.shared
        return EmberSnapshot.make(
            at: date, manualStart: fast.start, heavyCarbs: fast.heavyCarbs,
            mode: preferences?.mode ?? store.selectedMode,
            settings: preferences?.settings ?? store.settings,
            religious: preferences?.religious ?? store.religious,
            religiousSince: preferences?.religiousSince ?? store.religiousSince,
            religiousEndedAt: fast.religiousEndedAt)
    }

    /// The start of the longest fast that "I ate" would end.
    private func longStart(_ snapshot: EmberSnapshot) -> Date {
        snapshot.now.addingTimeInterval(-snapshot.guardElapsedHours * 3600)
    }

    private func noteLocalChange() {
        let now = Date()
        let current = localFast()
        guard let known = knownFast else {
            knownFast = current
            // A fresh install has nothing to say and must not override the other device.
            changedAt = current == .none ? .distantPast : now
            return
        }
        guard current != known else { return }
        let before = snapshot(of: known, at: now)
        // Every route on this device goes through FastController, so leaving a long fast was
        // confirmed here, by a hold or an intent confirmation.
        if before.requiresEndConfirmation && !snapshot(of: current, at: now).requiresEndConfirmation {
            confirmedLongStart = longStart(before)
        }
        knownFast = current
        changedAt = now
    }

    // MARK: - Sending

    private func send() {
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        #if os(iOS)
        guard session.isPaired, session.isWatchAppInstalled else { return }
        #endif
        let store = SharedStore.shared
        var payload = Payload(fast: knownFast ?? localFast(), changedAt: changedAt,
                              confirmedLongStart: confirmedLongStart,
                              safetyAcknowledged: store.safetyAcknowledged, preferences: nil)
        #if os(iOS)
        payload.preferences = Preferences(mode: store.selectedMode, settings: store.settings,
                                          religious: store.religious, religiousSince: store.religiousSince,
                                          unlocked: store.isUnlocked)
        #endif
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        guard let data = try? encoder.encode(payload), data != lastSent else { return }
        let message: [String: Any] = [payloadKey: data]
        // Kept by the system and delivered when the other app next runs.
        do {
            try session.updateApplicationContext(message)
            lastSent = data
        } catch {
            lastSent = nil
        }
        // Wakes the iPhone app, or updates the watch at once while its app is open.
        if session.isReachable {
            session.sendMessage(message, replyHandler: nil, errorHandler: nil)
        }
    }

    // MARK: - Receiving

    private func receive(_ data: Data) {
        let previous = applying
        applying = Task {
            await previous?.value
            guard let payload = try? JSONDecoder().decode(Payload.self, from: data) else { return }
            await apply(payload)
        }
    }

    private func apply(_ payload: Payload) async {
        noteLocalChange()
        isApplying = true
        let store = SharedStore.shared
        let isNewer = payload.changedAt > changedAt
        // Decided before anything changes, against the fast as it is here now.
        let accepted = isNewer && mayReplace(localFast(), with: payload)
        var changed = false

        #if os(watchOS)
        if let preferences = payload.preferences { changed = applyPreferences(preferences) }
        #endif
        if payload.safetyAcknowledged && !store.safetyAcknowledged {
            store.safetyAcknowledged = true
            changed = true
        }

        if accepted {
            if localFast() != payload.fast {
                await write(payload.fast)
                changed = true
            }
            knownFast = payload.fast
            changedAt = payload.changedAt
            if let confirmed = payload.confirmedLongStart { confirmedLongStart = confirmed }
        } else if isNewer {
            // The other device would end a long fast that nobody confirmed. The fast here stays,
            // and is sent back as the newer state.
            changedAt = max(Date(), payload.changedAt.addingTimeInterval(1))
            lastSent = nil
        }
        isApplying = false

        if changed {
            await FastController.refresh()
            NotificationCenter.default.post(name: Self.didApply, object: nil)
        }
        sync()
    }

    /// The 24 hour rule, as on every other route: a long fast is only ended or cut short when the
    /// other device confirmed that same fast. Judged at the moment of the change over there.
    private func mayReplace(_ local: Fast, with payload: Payload) -> Bool {
        let moment = min(payload.changedAt, Date())
        let before = snapshot(of: local, at: moment)
        guard before.requiresEndConfirmation else { return true }
        if snapshot(of: payload.fast, at: moment, preferences: payload.preferences).requiresEndConfirmation {
            return true
        }
        guard let confirmed = payload.confirmedLongStart else { return false }
        return abs(confirmed.timeIntervalSince(longStart(before))) < 120
    }

    /// Mirrors a change the other device already made, through the same calls as any other route.
    private func write(_ fast: Fast) async {
        let store = SharedStore.shared
        let wasFasting = EmberSnapshot.current().isFasting
        if let start = fast.start {
            if store.startTime != start { await FastController.startAfterConfirmation(at: start) }
        } else if store.startTime != nil || (wasFasting && !snapshot(of: fast, at: Date()).isFasting) {
            await FastController.endAfterConfirmation()
        }
        store.lastMealHeavyCarbs = fast.heavyCarbs
        store.religiousEndedAt = fast.religiousEndedAt
    }

    #if os(watchOS)
    private func applyPreferences(_ new: Preferences) -> Bool {
        let store = SharedStore.shared
        let old = Preferences(mode: store.selectedMode, settings: store.settings, religious: store.religious,
                              religiousSince: store.religiousSince, unlocked: store.isUnlocked)
        guard new != old else { return false }
        if new.religious != old.religious { store.religious = new.religious }
        store.selectedMode = new.mode
        store.religiousSince = new.religiousSince
        store.settings = new.settings
        store.isUnlocked = new.unlocked
        return true
    }
    #endif
}

extension WatchSync: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
                             error: Error?) {
        let data = session.receivedApplicationContext[payloadKey] as? Data
        Task { @MainActor in
            if let data { self.receive(data) }
            self.scheduleSync()
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let data = applicationContext[payloadKey] as? Data else { return }
        Task { @MainActor in self.receive(data) }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard let data = message[payloadKey] as? Data else { return }
        Task { @MainActor in self.receive(data) }
    }

    #if os(iOS)
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        // The user switched to another watch.
        session.activate()
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.lastSent = nil
            self.scheduleSync()
        }
    }
    #endif
}

#if os(iOS)
extension AppDelegate {
    /// Runs at every launch, including the background launch a message from the watch causes.
    func application(_ application: UIApplication,
                     willFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        WatchSync.shared.activate()
        return true
    }
}
#endif
