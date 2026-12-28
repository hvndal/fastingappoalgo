import SwiftUI
import UIKit

/// The boot animation plays on the first run only, in front of the onboarding. Every later launch
/// goes straight home.
enum BootGate {
    static var played = false
}

/// Page 06, storyboard 01: the glass wakes, a beam of the five stage colours crosses, the
/// wordmark locks and the whole picture dissolves into the screen behind, at twice the
/// storyboard's speed. Any tap skips it.
struct BootView: View {
    private let sounds: Bool
    private let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var began = Date.now
    @State private var finished = false

    init(sounds: Bool, onFinish: @escaping () -> Void) {
        self.sounds = sounds
        self.onFinish = onFinish
    }

    private static let cell: CGFloat = 8
    /// The picture is timed in storyboard milliseconds; this many pass in each real one.
    private static let speed: Double = 2
    private static let beam: [UInt32] = [0xE8A33D, 0xA8462A, 0xEF7B2D, 0x1C6FA8, 0x6568AD]
    private static let above: [[String]] = [SpriteData.dates[0], SpriteData.boiledEgg[0], SpriteData.brothBowl[0],
                                SpriteData.saltShaker[0], SpriteData.waterGlass[0], SpriteData.twoCandles[0],
                                SpriteData.crescentLantern[0], SpriteData.sunrise[0], SpriteData.sunset[0],
                                SpriteData.nightStars[0]]
    private static let below: [[String]] = [SpriteData.breadLoaf[0], SpriteData.soupPot[0], SpriteData.appleAndHoney[0],
                                SpriteData.forkAndSpoon[0], SpriteData.fed[0], SpriteData.settling[0],
                                SpriteData.fatBurn[0], SpriteData.ketosis[0], SpriteData.deep[0],
                                SpriteData.idle[0]]

    var body: some View {
        Group {
            if reduceMotion {
                ZStack {
                    Theme.glass
                    wordmark(milliseconds: 1000)
                }
            } else {
                TimelineView(.animation) { timeline in
                    picture(at: timeline.date.timeIntervalSince(began) * 1000 * Self.speed)
                }
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .accessibilityHidden(true)
        .task { await run() }
    }

    private func run() async {
        BootGate.played = true
        began = .now
        if reduceMotion {
            try? await Task.sleep(for: .milliseconds(600))
        } else {
            try? await Task.sleep(for: .milliseconds(450))
            // A tap may have skipped it while this was waiting.
            if Task.isCancelled || finished { return }
            Haptics.boot()
            // C5 E5 G5 C6. The ambient audio category keeps the silent switch in charge.
            if sounds { Chiptune.play([523.25, 659.25, 783.99, 1046.5]) }
            try? await Task.sleep(for: .milliseconds(250))
        }
        if Task.isCancelled { return }
        finish()
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        onFinish()
    }

    private func picture(at milliseconds: Double) -> some View {
        // Ease out over the last 400 ms.
        let linear = min(1, max(0, (milliseconds - 1000) / 400))
        let dissolve = 1 - (1 - linear) * (1 - linear)
        return ZStack {
            Canvas { context, size in draw(&context, size: size, milliseconds: milliseconds) }
            if milliseconds >= 600 {
                VStack(spacing: 56) {
                    mosaic(Self.above, milliseconds: milliseconds)
                    wordmark(milliseconds: milliseconds)
                        .offset(y: milliseconds < 900 ? -64 : 0)
                    mosaic(Self.below, milliseconds: milliseconds)
                }
                .padding(.horizontal, 28)
                .frame(maxWidth: 460)
            }
        }
        .mask { DitherMask(progress: dissolve) }
    }

    private func draw(_ context: inout GraphicsContext, size: CGSize, milliseconds: Double) {
        let side = Self.cell
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.glass))

        // Dots wake behind a scanline that steps down the glass.
        let scan = CGFloat(floor(min(1, milliseconds / 240) * Double(size.height / side))) * side
        var asleep = Path()
        var awake = Path()
        for y in stride(from: CGFloat(8), to: size.height, by: 16) {
            for x in stride(from: CGFloat(8), to: size.width, by: 16) {
                let dot = CGRect(x: x, y: y, width: 2, height: 2)
                if y < scan && milliseconds < 600 { awake.addRect(dot) } else { asleep.addRect(dot) }
            }
        }
        context.fill(asleep, with: .color(Theme.glassText.opacity(0.14)))
        context.fill(awake, with: .color(Theme.glassText.opacity(0.45)))

        if milliseconds < 240 {
            context.fill(Path(CGRect(x: size.width / 2 - side / 2, y: size.height / 2 - side / 2,
                                     width: side, height: side)), with: .color(Theme.ember))
        }
        if milliseconds < 600 {
            context.fill(Path(CGRect(x: 0, y: scan, width: size.width, height: 4)), with: .color(Theme.ember))
        }

        // The beam: five bands, three cells tall, sparse at the tail.
        guard milliseconds >= 240, milliseconds < 900 else { return }
        let head = CGFloat(min(1, (milliseconds - 240) / 360)) * size.width
        let fade = max(0, (milliseconds - 600) / 300)
        let top = (size.height / 2 / side).rounded(.down) * side - side * 7
        let columns = Int(head / side)
        for (band, hex) in Self.beam.enumerated() {
            var path = Path()
            for row in (band * 3)..<(band * 3 + 3) {
                for column in 0..<columns {
                    let density = min(1, Double(CGFloat(column) * side / (size.width * 0.6)))
                    let threshold = Morph.threshold(x: column, y: row)
                    guard threshold < density, threshold >= fade else { continue }
                    path.addRect(CGRect(x: CGFloat(column) * side, y: top + CGFloat(row) * side,
                                        width: side, height: side))
                }
            }
            context.fill(path, with: .color(Color(hex: hex)), style: FillStyle(antialiased: false))
        }
    }

    private func wordmark(milliseconds: Double) -> some View {
        let locked = milliseconds >= 900
        return VStack(spacing: 10) {
            Text(verbatim: "EMBER")
                .foregroundStyle(locked ? Theme.glassText : Color(hex: 0x7A6B5F))
            Text(verbatim: "STATE")
                .foregroundStyle(Theme.ember)
                .opacity(locked ? 1 : 0)
            HStack(spacing: 0) {
                ForEach([0xE8A33D, 0xEF7B2D, 0x1C6FA8, 0x6568AD] as [UInt32], id: \.self) { hex in
                    Color(hex: hex).frame(width: 48, height: 8)
                }
            }
            .opacity(locked ? 1 : 0)
        }
        .font(.emberPixel(32, bold: true, relativeTo: nil))
    }

    private func mosaic(_ sprites: [[String]], milliseconds: Double) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 24) {
            ForEach(Array(sprites.enumerated()), id: \.offset) { index, rows in
                PixelGrid(rows: rows)
                    .frame(width: 48, height: 48)
                    .opacity(milliseconds >= 700 + Double((index * 7) % 10) * 20 ? 1 : 0)
            }
        }
    }
}

/// Removes 8pt cells in the same ordered order the sprites change in.
private struct DitherMask: View {
    let progress: Double

    var body: some View {
        Canvas { context, size in
            guard progress > 0 else {
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black))
                return
            }
            var kept = Path()
            for row in 0...Int(size.height / 8) {
                for column in 0...Int(size.width / 8) where Morph.threshold(x: column, y: row) >= progress {
                    kept.addRect(CGRect(x: column * 8, y: row * 8, width: 8, height: 8))
                }
            }
            context.fill(kept, with: .color(.black), style: FillStyle(antialiased: false))
        }
        .ignoresSafeArea()
    }
}
