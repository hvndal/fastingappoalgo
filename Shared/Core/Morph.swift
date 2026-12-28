import Foundation

/// The slow change between stages: each cell flips to the next sprite when the stage's
/// progress passes that cell's fixed threshold. Matches the rule on Figma page 07.
public enum Morph {
    private static let bayer: [[Int]] = [
        [0, 32, 8, 40, 2, 34, 10, 42], [48, 16, 56, 24, 50, 18, 58, 26],
        [12, 44, 4, 36, 14, 46, 6, 38], [60, 28, 52, 20, 62, 30, 54, 22],
        [3, 35, 11, 43, 1, 33, 9, 41], [51, 19, 59, 27, 49, 17, 57, 25],
        [15, 47, 7, 39, 13, 45, 5, 37], [63, 31, 55, 23, 61, 29, 53, 21],
    ]

    public static func threshold(x: Int, y: Int) -> Double {
        let jitter = Double((37 * x + 91 * y + 17 * x * y) % 101) / 101 - 0.5
        return (Double(bayer[y % 8][x % 8]) + 0.5 + 0.9 * jitter) / 64
    }

    /// Progress toward the next sprite, in 30 minute steps. Zero from ketosis onward:
    /// the art never counts down toward a 24 hour fast.
    public static func progress(elapsedHours: Double, heavyCarbs: Bool) -> Double {
        let phase = PhaseEngine.phase(elapsedHours: elapsedHours, heavyCarbs: heavyCarbs)
        guard phase < .ketosis, let next = FastingPhase(rawValue: phase.rawValue + 1) else { return 0 }
        let from = PhaseEngine.startHour(of: phase, heavyCarbs: heavyCarbs)
        let to = PhaseEngine.startHour(of: next, heavyCarbs: heavyCarbs)
        let stepped = (elapsedHours * 2).rounded(.down) / 2
        return min(1, max(0, (stepped - from) / (to - from)))
    }

    public static func blend(_ current: [String], _ next: [String], progress: Double) -> [String] {
        guard progress > 0 else { return current }
        return current.enumerated().map { y, row in
            let target = Array(y < next.count ? next[y] : row)
            return String(row.enumerated().map { x, cell in
                x < target.count && progress >= threshold(x: x, y: y) ? target[x] : cell
            })
        }
    }
}
