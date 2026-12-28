import Foundation

/// The one rule about ending a long fast. Every route goes through this, by way of FastController.
public enum EndGuard {
    /// From this many hours on, a fast can never be ended by a single tap.
    public static let confirmationHours = 24.0

    public static func requiresConfirmation(elapsedHours: Double) -> Bool {
        elapsedHours >= confirmationHours
    }

    /// Whether moving the start from `current` to `proposed` would turn a long fast into a short
    /// one, which counts as ending it.
    public static func startChangeRequiresConfirmation(current: Date, proposed: Date, now: Date) -> Bool {
        requiresConfirmation(elapsedHours: PhaseEngine.elapsedHours(start: current, now: now))
            && !requiresConfirmation(elapsedHours: PhaseEngine.elapsedHours(start: proposed, now: now))
    }
}
