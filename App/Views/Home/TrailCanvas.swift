import SwiftUI

/// What the trail shows. Nothing is ever drawn or named ahead of "now".
enum HomeTrail: Equatable {
    /// Eating: a path not yet started.
    case idle
    case food(elapsedHours: Double, heavyCarbs: Bool)
    /// A dry fast. With a window, `progress` places "now" between its start and its end.
    case dry(startLabel: String, endLabel: String?, progress: Double?)
}

/// The walked trail, the NOW flag and the fog ahead of it. History scrolls left under a fixed
/// "now"; there is no end marker, percentage or countdown.
struct TrailCanvas: View, Equatable {
    let layout: HomeLayout
    let trail: HomeTrail
    let fog: UInt32
    let fogShade: UInt32

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                switch trail {
                case .idle:
                    drawIdle(context)
                case .food(let elapsed, let heavyCarbs):
                    drawFood(context, elapsed: elapsed, heavyCarbs: heavyCarbs)
                case .dry(let startLabel, let endLabel, let progress):
                    drawDry(context, startLabel: startLabel, endLabel: endLabel, progress: progress)
                }
            }
            if case .dry(_, .some, _) = trail {
                PixelGrid(rows: SpriteData.crescentLantern[0])
                    .frame(width: 48, height: 48)
                    .offset(x: dryEndX - 24, y: layout.trailY - 44)
            }
        }
        .frame(width: layout.size.width, height: layout.size.height, alignment: .topLeading)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var dryStartX: CGFloat { layout.trailLeft + 42 }
    private var dryEndX: CGFloat { layout.trailRight - 48 }

    private func drawIdle(_ context: GraphicsContext) {
        let dashes = stride(from: layout.trailLeft + 24, through: layout.trailRight - 30, by: 18).map {
            CGRect(x: $0, y: layout.trailY, width: 6, height: 3)
        }
        context.fillCells(dashes, Color(hex: 0x7A6B5F))
    }

    private func post(_ context: GraphicsContext, at x: CGFloat) {
        context.fillCell(x - 3, layout.trailY - 3, 6, 12, Theme.cream)
    }

    private func label(_ context: GraphicsContext, _ text: String, x: CGFloat, anchor: UnitPoint = .top) {
        let resolved = context.resolve(Text(verbatim: text)
            .font(.emberPixel(11, relativeTo: nil))
            .kerning(0.5)
            .foregroundColor(Theme.cream))
        context.draw(resolved, at: CGPoint(x: x, y: layout.trailY + 12), anchor: anchor)
    }

    private func flag(_ context: GraphicsContext, at x: CGFloat) {
        context.fillCell(x, layout.trailY - 24, 3, 30, Theme.cream)
        let pennant = [15, 12, 9, 6].enumerated().map { row, width in
            CGRect(x: x + 3, y: layout.trailY - 24 + CGFloat(row) * 3, width: CGFloat(width), height: 3)
        }
        context.fillCells(pennant, Theme.ember)
    }

    private func drawFood(_ context: GraphicsContext, elapsed: Double, heavyCarbs: Bool) {
        let now = layout.nowX
        drawFog(context, from: now + 12)

        func x(_ hours: Double) -> CGFloat {
            (now - CGFloat(elapsed - hours) * layout.pointsPerHour).rounded()
        }
        let reached = FastingPhase.allCases.filter {
            PhaseEngine.startHour(of: $0, heavyCarbs: heavyCarbs) <= elapsed
        }
        for phase in reached {
            let start = PhaseEngine.startHour(of: phase, heavyCarbs: heavyCarbs)
            let end = FastingPhase(rawValue: phase.rawValue + 1)
                .map { min(PhaseEngine.startHour(of: $0, heavyCarbs: heavyCarbs), elapsed) } ?? elapsed
            let left = max(x(start), layout.trailLeft)
            let right = min(x(end), now)
            if right > left {
                context.fillCell(left, layout.trailY, right - left, 6, Theme.trailColor(for: phase))
            }
        }
        for phase in reached {
            let hours = PhaseEngine.startHour(of: phase, heavyCarbs: heavyCarbs)
            let at = x(hours)
            guard at - 3 >= layout.trailLeft else { continue }
            post(context, at: at)
            if at <= now - 44 {
                label(context, "\(Int(hours))H", x: at - 4, anchor: .topLeading)
            }
        }
        flag(context, at: now)
        label(context, String(localized: "NOW"), x: now + 2)
    }

    private func drawDry(_ context: GraphicsContext, startLabel: String, endLabel: String?, progress: Double?) {
        let start = dryStartX, end = dryEndX
        let now = progress.map {
            ((start + CGFloat(min(max($0, 0), 1)) * (end - start)) / 6).rounded() * 6
        } ?? layout.nowX
        drawFog(context, from: now + 12)
        if now > start {
            context.fillCell(start, layout.trailY, now - start, 6, Color(hex: 0x8FC4F5))
        }
        post(context, at: start)
        flag(context, at: now)
        label(context, startLabel, x: max(layout.trailLeft + 12, start - 18), anchor: .topLeading)

        // "NOW" gives way where it would run into the start or end times.
        let startWidth = CGFloat(startLabel.count) * 8 + 24
        let clearOfStart = now - layout.trailLeft > startWidth
        let clearOfEnd = endLabel == nil || end - now > 60
        if clearOfStart && clearOfEnd {
            label(context, String(localized: "NOW"), x: now + 2)
        }
        if let endLabel {
            let width = max(80, CGFloat(endLabel.count) * 8 + 16)
            let centre = min(end - 3, layout.trailRight - width / 2 - 8)
            context.fillCell(centre - width / 2, layout.trailY + 11, width, 16, Theme.earth)
            label(context, endLabel, x: centre)
        }
    }

    /// Ordered-dither fog in 6pt cells, in wavy bands of two shades, thinning at its edges.
    private func drawFog(_ context: GraphicsContext, from fromX: CGFloat) {
        let bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
        let top = layout.grassY - 48
        let rows = Int(((layout.trailY + 30 - top) / 6).rounded(.up))
        let columns = max(0, Int(((layout.trailRight - fromX) / 6).rounded(.up)))
        var light: [CGRect] = [], shade: [CGRect] = []
        for row in 0..<max(0, rows) {
            let edge: Double = row < 2 ? 0.3 : row < 4 ? 0.6 : row >= rows - 2 ? 0.55 : 1
            for column in 0..<columns {
                let x = fromX + CGFloat(column) * 6
                let y = top + CGFloat(row) * 6
                let cover = min(1, Double(x - fromX) / 90)
                let wave = 0.12 * sin(Double(x + 2 * y) / 17)
                guard (Double(bayer[row % 4][column % 4]) + 0.5) / 16 < (cover + wave) * edge else { continue }
                let band = Int(((Double(row) + 2 * sin(Double(column) / 5)) / 3).rounded(.down))
                let rect = CGRect(x: x, y: y, width: 6, height: 6)
                if band.isMultiple(of: 2) { light.append(rect) } else { shade.append(rect) }
            }
        }
        context.fillCells(light, Color(hex: fog))
        context.fillCells(shade, Color(hex: fogShade))
    }
}
