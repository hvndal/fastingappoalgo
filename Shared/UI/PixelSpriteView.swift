import SwiftUI

enum SpriteKind {
    case idle, fed, settling, fatBurn, ketosis, deep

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

    var frames: [[String]] {
        switch self {
        case .idle: return SpriteData.idle
        case .fed: return SpriteData.fed
        case .settling: return SpriteData.settling
        case .fatBurn: return SpriteData.fatBurn
        case .ketosis: return SpriteData.ketosis
        case .deep: return SpriteData.deep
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

    @Environment(\.isLuminanceReduced) private var dimmed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let frames = kind.frames
        if animated && !dimmed && !reduceMotion && frames.count > 1 {
            TimelineView(.periodic(from: .now, by: 0.45)) { timeline in
                let index = Int(timeline.date.timeIntervalSinceReferenceDate / 0.45) % frames.count
                PixelGrid(rows: frames[index], greenScreen: greenScreen)
            }
        } else {
            PixelGrid(rows: frames[0], greenScreen: greenScreen, outline: dimmed)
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
