import AVFoundation
import UIKit

/// Square-wave blips synthesized in code, so there are no audio assets.
@MainActor
enum Chiptune {
    private static var player: AVAudioPlayer?

    static func play(_ notes: [Double]) {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        player = try? AVAudioPlayer(data: wav(notes))
        player?.play()
    }

    private static func wav(_ notes: [Double]) -> Data {
        let rate = 22_050
        let samplesPerNote = rate / 12
        var samples = Data()
        for note in notes {
            for i in 0..<samplesPerNote {
                let high = (Double(i) * note / Double(rate)).truncatingRemainder(dividingBy: 1) < 0.5
                let fade = 1 - Double(i) / Double(samplesPerNote)
                let value = Int16((high ? 1.0 : -1.0) * 5000 * fade)
                withUnsafeBytes(of: value.littleEndian) { samples.append(contentsOf: $0) }
            }
        }
        var data = Data()
        func text(_ s: String) { data.append(contentsOf: Array(s.utf8)) }
        func u32(_ v: Int) { withUnsafeBytes(of: UInt32(v).littleEndian) { data.append(contentsOf: $0) } }
        func u16(_ v: Int) { withUnsafeBytes(of: UInt16(v).littleEndian) { data.append(contentsOf: $0) } }
        text("RIFF"); u32(36 + samples.count); text("WAVEfmt "); u32(16); u16(1); u16(1)
        u32(rate); u32(rate * 2); u16(2); u16(16); text("data"); u32(samples.count)
        data.append(samples)
        return data
    }
}

@MainActor
enum Haptics {
    /// The "Haptics" switch in settings. On unless turned off. Every haptic here checks it.
    static let enabledKey = "haptics"

    static var enabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }

    /// Ember arriving. Starting a fast feels no heavier than ending one.
    static func flip(on: Bool) {
        impact(.medium)
    }

    /// The wordmark locking at the end of the boot animation.
    static func boot() {
        impact(.soft)
    }

    private static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
}
