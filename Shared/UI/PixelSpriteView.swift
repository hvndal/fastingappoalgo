import SwiftUI

enum SpriteKind {
    case idle, fed, settling, fatBurn, ketosis, deep
    /// Home v2 stations: the pot you eat from, the fire not yet lit, the long fast and the dry fast.
    case soupPot, unlitLogs, cautionLamp, crescentLantern

    init(_ phase: FastingPhase?) {
        switch phase {
        case nil: self = .idle
        case .fed?: self = .fed
        case .settling?: self = .settling
        case .fatBurn?: self = .fatBurn
        case .ketosis?: self = .ketosis
        case .deep?: self = .deep
        }
    }

    /// What stands at the "Not eating" end: unlit logs while eating, a lantern for a dry fast,
    /// a caution lamp from 24 hours, otherwise the stage fire.
    static func station(for snapshot: EmberSnapshot) -> SpriteKind {
        guard snapshot.isFasting else { return .unlitLogs }
        if snapshot.isDry { return .crescentLantern }
        if EndGuard.requiresConfirmation(elapsedHours: snapshot.elapsedHours) { return .cautionLamp }
        return SpriteKind(snapshot.phase)
    }

    /// The sprite this one slowly turns into. Nil from ketosis on: the art never counts down
    /// toward a 24 hour fast.
    var next: SpriteKind? {
        switch self {
        case .fed: return .settling
        case .settling: return .fatBurn
        case .fatBurn: return .ketosis
        default: return nil
        }
    }

    /// Frame `index` blended `morph` of the way into the next sprite.
    func frame(_ index: Int, morph: Double = 0) -> [String] {
        let rows = frames[index % frames.count]
        guard morph > 0, let next else { return rows }
        return Morph.blend(rows, next.frames[index % next.frames.count], progress: morph)
    }

    var frames: [[String]] {
        switch self {
        case .idle: return SpriteData.idle
        case .fed: return SpriteData.fed
        case .settling: return SpriteData.settling
        case .fatBurn: return SpriteData.fatBurn
        case .ketosis: return SpriteData.ketosis
        case .deep: return SpriteData.deep
        case .soupPot: return SpriteData.soupPot
        case .unlitLogs: return SpriteData.unlitLogs
        case .cautionLamp: return SpriteData.cautionLamp
        case .crescentLantern: return SpriteData.crescentLantern
        }
    }
}

/// Draws an integer grid with hard pixel edges. `outline` keeps only edge pixels for Always-On.
struct PixelGrid: View {
    let rows: [String]
    var greenScreen = false
    var outline = false

    var body: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            let cells = rows.map(Array.init)
            guard let width = cells.first?.count, width > 0 else { return }
            let side = floor(min(size.width / CGFloat(width), size.height / CGFloat(cells.count)) * 3) / 3
            let origin = CGPoint(x: (size.width - side * CGFloat(width)) / 2,
                                 y: (size.height - side * CGFloat(cells.count)) / 2)

            func filled(_ x: Int, _ y: Int) -> Bool {
                y >= 0 && y < cells.count && x >= 0 && x < cells[y].count && cells[y][x] != "."
            }

            for (y, row) in cells.enumerated() {
                for (x, key) in row.enumerated() where key != "." {
                    if outline && filled(x - 1, y) && filled(x + 1, y) && filled(x, y - 1) && filled(x, y + 1) {
                        continue
                    }
                    let hex = SpriteData.palette[key] ?? 0xFFFFFF
                    let color = outline ? Color.white.opacity(0.6)
                        : Color(hex: greenScreen ? Theme.greenShade(for: hex) : hex)
                    let rect = CGRect(x: origin.x + CGFloat(x) * side, y: origin.y + CGFloat(y) * side,
                                      width: side, height: side)
                    context.fill(Path(rect), with: .color(color), style: FillStyle(antialiased: false))
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct PixelSpriteView: View {
    let kind: SpriteKind
    var animated = false
    var greenScreen = false
    /// Progress toward the next stage sprite, from `Morph.progress`.
    var morph = 0.0

    @Environment(\.isLuminanceReduced) private var dimmed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if animated && !dimmed && !reduceMotion && kind.frames.count > 1 {
            TimelineView(.periodic(from: .now, by: 0.45)) { timeline in
                let index = Int(timeline.date.timeIntervalSinceReferenceDate / 0.45) % kind.frames.count
                PixelGrid(rows: kind.frame(index, morph: morph), greenScreen: greenScreen)
            }
        } else {
            PixelGrid(rows: kind.frame(0, morph: morph), greenScreen: greenScreen, outline: dimmed)
        }
    }
}

struct EmberBuddyView: View {
    let phase: FastingPhase?
    var greenScreen = false

    var body: some View {
        // Faces: 0 full, 1 calm, 2 busy, 3 sparkly, 4 sleepy, 5 asleep.
        let face = phase.map(\.rawValue) ?? 5
        PixelGrid(rows: SpriteData.buddy[face], greenScreen: greenScreen)
    }
}
