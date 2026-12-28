import SwiftUI

/// Where everything on the home screen sits, worked out from the space available. All values
/// are points in the full screen, safe areas included.
struct HomeLayout: Equatable {
    enum Kind: Equatable {
        /// One column: any iPhone, and narrow iPad windows.
        case phone
        /// A tall, wide window: the Right now card sits beside the readout.
        case pad
        /// Wider than tall: readout and card on the left, the path switch on the right.
        case wide
    }

    /// The path switch is drawn in this space and scaled.
    static let switchSize = CGSize(width: 358, height: 282)
    /// Height of the switch down to the underline of its labels.
    static let switchInkHeight: CGFloat = 276

    let size: CGSize
    let kind: Kind
    /// Too short for a link under the switch, so links take the place of a readout line.
    let isShort: Bool
    let margin: CGFloat
    let headerY: CGFloat
    /// Top of the readout: the small line above the big time.
    let eyebrowY: CGFloat
    let numeralSize: CGFloat
    let controlOrigin: CGPoint
    let controlScale: CGFloat
    let trailY: CGFloat
    let grassY: CGFloat
    let hillsTop: CGFloat
    let trailLeft: CGFloat
    let trailRight: CGFloat
    let pointsPerHour: CGFloat

    init(size: CGSize, safeTop: CGFloat) {
        let width = size.width, height = size.height
        self.size = size
        kind = width >= 700 ? (width > height ? .wide : .pad) : .phone
        isShort = kind == .phone && height < 700

        var scale: CGFloat = 1
        let controlY: CGFloat
        let controlX: CGFloat
        // Distances from the switch up to the trail, then to the grass, then to the hilltops.
        let steps: (trail: CGFloat, grass: CGFloat, hills: CGFloat)

        switch kind {
        case .phone:
            margin = width >= 430 ? 24 : 20
            headerY = max(safeTop, 20)
            let offset: CGFloat = isShort ? 60 : height >= 940 ? 64 : height < 840 ? 54 : 58
            eyebrowY = headerY + offset
            numeralSize = height < 840 ? 80 : 96
            scale = min(1, (width - 16) / Self.switchSize.width)
            controlY = isShort ? height - 340 : height - 108 - Self.switchSize.height * scale
            controlX = floor((width - Self.switchSize.width * scale) / 2)
            steps = height >= 940 ? (42, 24, 90) : height < 840 ? (26, 18, 54) : (36, 22, 68)
            trailLeft = 0
            trailRight = width
            pointsPerHour = width >= 430 ? 13 : 12
        case .pad:
            margin = 48
            headerY = safeTop + 12
            eyebrowY = headerY + 88
            numeralSize = 96
            scale = height >= 1000 ? 4.0 / 3 : 1
            controlY = height - 94 - Self.switchSize.height * scale
            controlX = floor((width - Self.switchSize.width * scale) / 2)
            steps = height >= 1000 ? (46, 34, 120) : (36, 22, 68)
            trailLeft = 0
            trailRight = width
            pointsPerHour = 18
        case .wide:
            margin = 40
            headerY = max(safeTop, 28)
            eyebrowY = headerY + 66
            numeralSize = 96
            scale = height >= 800 && width >= 1100 ? 4.0 / 3 : 1
            controlY = height - 49 - Self.switchSize.height * scale
            controlX = width - 48 - Self.switchSize.width * scale
            steps = scale > 1 ? (46, 34, 80) : (26, 18, 54)
            trailLeft = floor(width / 2)
            trailRight = width
            pointsPerHour = scale > 1 ? 18 : 12
        }

        controlScale = scale
        controlOrigin = CGPoint(x: controlX.rounded(.down), y: controlY.rounded())
        trailY = (controlY - steps.trail).rounded()
        grassY = trailY - steps.grass
        hillsTop = grassY - steps.hills
    }

    /// "Now" never moves: two thirds along the trail, on the 6pt grid.
    var nowX: CGFloat { ((trailLeft + 0.66 * (trailRight - trailLeft)) / 6).rounded() * 6 }

    /// Width of the Right now card: 362, less where the window cannot fit two of them.
    var cardWidth: CGFloat { min(362, (size.width - 2 * margin - 16) / 2) }

    /// Width of the readout column.
    var columnWidth: CGFloat {
        switch kind {
        case .phone: return size.width - 2 * margin
        case .pad: return cardWidth
        // Never under the path switch.
        case .wide: return min(362, controlOrigin.x - margin - 16)
        }
    }

    var controlFrame: CGRect {
        CGRect(origin: controlOrigin, size: CGSize(width: Self.switchSize.width * controlScale,
                                                   height: Self.switchSize.height * controlScale))
    }

    /// The groove Ember slides in.
    var leverTrackFrame: CGRect {
        CGRect(x: controlOrigin.x + 44 * controlScale, y: controlOrigin.y + 148 * controlScale,
               width: 270 * controlScale, height: 80 * controlScale)
    }

    /// The names and effects under the two places.
    var switchLabelFrame: CGRect {
        CGRect(x: controlOrigin.x, y: controlOrigin.y + 226 * controlScale,
               width: Self.switchSize.width * controlScale, height: 50 * controlScale)
    }
}
