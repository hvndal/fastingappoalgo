import SwiftUI

extension GraphicsContext {
    /// Many cells of one colour as one path, with hard edges.
    func fillCells(_ rects: [CGRect], _ color: Color) {
        guard !rects.isEmpty else { return }
        var path = Path()
        path.addRects(rects)
        fill(path, with: .color(color), style: FillStyle(antialiased: false))
    }

    func fillCell(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ color: Color) {
        fillCells([CGRect(x: x, y: y, width: width, height: height)], color)
    }
}

private func snap6(_ value: CGFloat) -> CGFloat { (value / 6).rounded() * 6 }

/// Sky, sun or moon, hills and ground, on a 6pt grid (Figma page 08). Redrawn only when the
/// layout or the time of day changes.
struct SkyWorldCanvas: View, Equatable {
    let size: CGSize
    let kind: HomeLayout.Kind
    let headerY: CGFloat
    /// Top of the readout, which the sun and moon stay level with.
    let readoutY: CGFloat
    let hillsTop: CGFloat
    let grassY: CGFloat
    let trailY: CGFloat
    /// Bottom of the path switch, or of the ground when there is none.
    let groundEnd: CGFloat
    let sky: SkyPhase
    let dark: Bool
    /// Increase Contrast: no dither.
    var flat = false
    /// No star is drawn behind these.
    var skyText: [CGRect] = []
    /// No pebble comes within 6pt of these.
    var groundText: [CGRect] = []

    var body: some View {
        Canvas { context, _ in
            let palette = sky.palette(dark: dark)
            drawSky(context, palette)
            drawCelestial(context)
            drawHills(context, palette)
            drawGround(context)
        }
        .frame(width: size.width, height: size.height)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    // MARK: - Sky

    /// Four rows of 6pt cells: half, half, then three quarters of the next colour.
    private func dither(_ y: CGFloat) -> [CGRect] {
        var rects: [CGRect] = []
        let columns = Int(size.width / 6) + 1
        for row in 0..<4 {
            for column in 0..<columns {
                let on: Bool
                switch row {
                case 0: on = column % 2 == 0
                case 1: on = column % 2 == 1
                case 2: on = column % 4 != 1
                default: on = column % 4 != 0
                }
                if on {
                    rects.append(CGRect(x: CGFloat(column) * 6, y: y + CGFloat(row) * 6, width: 6, height: 6))
                }
            }
        }
        return rects
    }

    private func drawSky(_ context: GraphicsContext, _ palette: SkyPalette) {
        let bands = palette.sky.map { Color(hex: $0) }
        context.fillCell(0, 0, size.width, size.height, bands[0])
        guard !flat else { return }
        // The top band stays solid so text sits on one colour.
        let top = (hillsTop - 12).rounded()
        for index in 1..<bands.count {
            let y = top + CGFloat(index - 1) * 24
            context.fillCell(0, y, size.width, 24, bands[index - 1])
            context.fillCells(dither(y), bands[index])
        }
        let rest = top + CGFloat(bands.count - 1) * 24
        context.fillCell(0, rest, size.width, max(0, grassY - rest), bands[bands.count - 1])
    }

    // MARK: - Sun, moon, stars, clouds

    private var discOrigin: CGPoint {
        let low = sky == .dawn || sky == .sunset
        switch kind {
        case .phone:
            let y = low ? hillsTop - 48 : readoutY + (sky == .night ? 18 : 24)
            return CGPoint(x: size.width - 102, y: y.rounded())
        case .pad:
            // Under the Right now card, clear of its text.
            let y = low ? hillsTop - 90 : hillsTop - 180
            return CGPoint(x: size.width - 162, y: y.rounded())
        case .wide:
            let y = sky == .night ? readoutY + 18 : readoutY + 26
            return CGPoint(x: (size.width * 0.79).rounded(), y: y.rounded())
        }
    }

    private func drawCelestial(_ context: GraphicsContext) {
        let origin = discOrigin
        switch sky {
        case .day:
            sun(context, origin, Color(hex: 0xFFD873))
            let rays: [(CGFloat, CGFloat)] = [(42, 0), (42, 90), (0, 42), (90, 42), (12, 12), (78, 12),
                                              (12, 78), (78, 78)]
            context.fillCells(rays.map {
                CGRect(x: origin.x - 18 + $0.0, y: origin.y - 18 + $0.1, width: 6, height: 6)
            }, Color(hex: 0xFFD873))
            cloud(context, CGPoint(x: (size.width * 0.46).rounded(), y: headerY + 12))
            if kind == .phone {
                cloud(context, CGPoint(x: size.width - 108, y: (hillsTop - 60).rounded()))
            }
        case .dawn:
            sun(context, origin, Color(hex: 0xF6C667))
        case .sunset:
            stars(context, Self.sunsetStars)
            sun(context, origin, Color(hex: 0xF6C667))
        case .night:
            stars(context, Self.nightStars)
            // Crescent: each row is (first column, last column + 1).
            let rows: [(Int, Int)] = [(3, 4), (1, 4), (1, 3), (0, 3), (0, 3), (0, 4), (0, 4), (1, 6),
                                      (1, 9), (3, 7)]
            context.fillCells(blockRows(rows, origin), Color(hex: 0xF6F4EA))
        }
    }

    private func blockRows(_ rows: [(Int, Int)], _ origin: CGPoint) -> [CGRect] {
        rows.enumerated().map { index, row in
            CGRect(x: origin.x + CGFloat(row.0) * 6, y: origin.y + CGFloat(index) * 6,
                   width: CGFloat(row.1 - row.0) * 6, height: 6)
        }
    }

    private func sun(_ context: GraphicsContext, _ origin: CGPoint, _ color: Color) {
        let disc: [(Int, Int)] = [(3, 7), (1, 9), (1, 9), (0, 10), (0, 10), (0, 10), (0, 10), (1, 9),
                                  (1, 9), (3, 7)]
        context.fillCells(blockRows(disc, origin), color)
        let glint: [(Int, Int)] = [(1, 3), (0, 4), (0, 4), (1, 3)]
        context.fillCells(blockRows(glint, CGPoint(x: origin.x + 6, y: origin.y + 6)), Color(hex: 0xF6F4EA))
    }

    private func cloud(_ context: GraphicsContext, _ origin: CGPoint) {
        context.fillCells([
            CGRect(x: origin.x + 18, y: origin.y, width: 30, height: 6),
            CGRect(x: origin.x + 6, y: origin.y + 6, width: 60, height: 6),
            CGRect(x: origin.x, y: origin.y + 12, width: 84, height: 6),
        ], Color(hex: 0xF6F4EA))
    }

    /// The clusters drawn on the 402 x 874 frame, as x, y and side. The sunset sky shows the
    /// right-hand column only.
    private static let nightStars: [(CGFloat, CGFloat, CGFloat)] = [
        (302, 88, 3), (310, 92, 3), (318, 96, 3), (207, 107, 3), (215, 111, 3), (304, 160, 3),
        (312, 164, 3), (320, 168, 3), (306, 232, 6), (314, 236, 3), (322, 240, 3), (308, 304, 3),
        (316, 308, 6),
    ]
    private static let sunsetStars: [(CGFloat, CGFloat, CGFloat)] = [
        (318, 96, 3), (320, 168, 3), (314, 236, 3), (322, 240, 3), (316, 308, 6),
    ]

    /// Right-hand stars keep their distance from the edge and heights follow the hills, so they
    /// sit as drawn at any size. A wide sky gets the pattern a second time, further left.
    private func stars(_ context: GraphicsContext, _ drawn: [(CGFloat, CGFloat, CGFloat)]) {
        let down = hillsTop / 358
        var rects: [CGRect] = []
        for shift in kind == .phone ? [0] : [0, CGFloat(250)] {
            for star in drawn {
                let x = star.0 > 250 ? size.width - (402 - star.0) - shift
                    : (star.0 / 402 * size.width).rounded() - shift / 2
                let rect = CGRect(x: x, y: (star.1 * down).rounded(), width: star.2, height: star.2)
                if !skyText.contains(where: { $0.intersects(rect.insetBy(dx: -4, dy: -4)) }) {
                    rects.append(rect)
                }
            }
        }
        context.fillCells(rects, Color(hex: 0xF6F4EA))
    }

    // MARK: - Hills and ground

    /// Hill silhouettes, one value per 6pt column: how far below its own top each one starts.
    private static let farProfile: [CGFloat] = [
        30, 30, 30, 30, 36, 36, 42, 42, 48, 48, 48, 48, 48, 42, 42, 36, 36, 30, 24, 24, 18, 18, 12, 12,
        12, 12, 12, 12, 12, 12, 18, 18, 12, 12, 12, 12, 6, 6, 6, 0, 0, 6, 6, 6, 12, 12, 18, 24, 30, 30,
        36, 36, 42, 42, 42, 42, 42, 36, 36, 36, 36, 36, 36, 36, 36, 36, 36,
    ]
    private static let nearProfile: [CGFloat] = [
        6, 0, 0, 0, 6, 6, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 18, 24, 24, 30, 30, 36, 36, 36, 30, 30,
        24, 24, 18, 18, 18, 18, 24, 24, 24, 18, 18, 12, 12, 6, 6, 0, 0, 0, 0, 6, 12, 12, 18, 18, 18, 18,
        18, 18, 18, 18, 18, 24, 24, 30, 30, 36, 36, 36, 36, 30, 24,
    ]

    private func ridge(_ profile: [CGFloat], top: CGFloat, scale: CGFloat) -> [CGRect] {
        (0..<(Int(size.width / 6) + 1)).map { column in
            let y = top + snap6(profile[column % profile.count] * scale)
            return CGRect(x: CGFloat(column) * 6, y: y, width: 6, height: max(0, grassY + 6 - y))
        }
    }

    private func drawHills(_ context: GraphicsContext, _ palette: SkyPalette) {
        let scale = max(0, grassY - hillsTop) / 68
        context.fillCells(ridge(Self.farProfile, top: grassY - (62 * scale).rounded(), scale: scale),
                          Color(hex: palette.farHills))
        context.fillCells(ridge(Self.nearProfile, top: grassY - (42 * scale).rounded(), scale: scale),
                          Color(hex: palette.nearHills))
    }

    /// The pebbles of one 402 x 336 patch: x, y, side.
    private static let pebbles: [(CGFloat, CGFloat, CGFloat)] = [
        (0, 0, 6), (166, 274, 3), (249, 55, 6), (332, 192, 3), (22, 329, 3), (105, 110, 6), (188, 247, 3),
        (271, 28, 3), (354, 165, 6), (44, 302, 3), (127, 83, 3), (293, 1, 3), (376, 138, 3), (66, 275, 6),
        (149, 56, 3), (5, 111, 3), (171, 29, 6), (337, 303, 3), (27, 84, 6),
    ]

    private func drawGround(_ context: GraphicsContext) {
        let grass = Color(hex: sky.palette(dark: dark).grass)
        context.fillCell(0, grassY, size.width, 12, grass)
        var tufts: [CGRect] = []
        for x in stride(from: CGFloat(12), to: size.width, by: 42) {
            tufts.append(CGRect(x: x, y: grassY - 6, width: 6, height: 6))
            tufts.append(CGRect(x: x + 12, y: grassY - 3, width: 3, height: 3))
        }
        context.fillCells(tufts, grass)

        context.fillCell(0, grassY + 12, size.width, max(0, size.height - grassY - 12), Theme.earth)
        var from = grassY + 12
        for (start, hex) in [(snap6(trailY + 90), UInt32(0x2B2623)), (snap6(groundEnd - 48), UInt32(0x1F1C1A))] {
            let y = max(start, from)
            context.fillCells(dither(y), Color(hex: hex))
            context.fillCell(0, y + 24, size.width, max(0, size.height - y - 24), Color(hex: hex))
            from = y + 24
        }

        var stones: [CGRect] = []
        let keepClear = groundText.map { $0.insetBy(dx: -6, dy: -6) }
        for tileY in stride(from: trailY + 40, to: size.height, by: 336) {
            for tileX in stride(from: CGFloat(11), to: size.width, by: 402) {
                for pebble in Self.pebbles {
                    let stone = CGRect(x: tileX + pebble.0, y: tileY + pebble.1,
                                       width: pebble.2, height: pebble.2)
                    if stone.maxX <= size.width, stone.maxY <= size.height,
                       !keepClear.contains(where: { $0.intersects(stone) }) {
                        stones.append(stone)
                    }
                }
            }
        }
        context.fillCells(stones, Color(hex: 0x7A6B5F).opacity(0.55))
    }
}
