import AppIntents
import SwiftUI

/// A lock screen image listing when each phase begins. The clock times are fixed at
/// the start of a fast, so the picture stays correct without ever updating.
struct WallpaperContent: View {
    let snapshot: EmberSnapshot

    var body: some View {
        let start = snapshot.start ?? snapshot.now
        let green = snapshot.settings.greenScreen
        VStack(spacing: 0) {
            // Leave the top for the lock screen clock.
            Spacer().frame(height: 300)
            PixelGrid(rows: SpriteData.fatBurn[0], greenScreen: green).frame(width: 120, height: 120)
            VStack(alignment: .leading, spacing: 14) {
                ForEach(FastingPhase.allCases, id: \.self) { phase in
                    HStack(spacing: 12) {
                        PixelGrid(rows: SpriteKind(phase).frames[0], greenScreen: green).frame(width: 40, height: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(phase.title).font(.pixelLabel(.subheadline))
                            Text(PhaseEngine.date(of: phase, start: start, heavyCarbs: snapshot.heavyCarbs),
                                 format: .dateTime.weekday(.abbreviated).hour().minute())
                                .font(.footnote.monospacedDigit())
                                .opacity(0.8)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
            .padding(.horizontal, 56)
            .padding(.top, 24)
            Spacer()
            Text("Estimated windows. Not medical advice.")
                .font(.caption2)
                .opacity(0.6)
                .padding(.bottom, 130)
        }
        .foregroundStyle(Theme.glassText)
        .frame(width: 393, height: 852)
        .background(Theme.screen(green: green))
        .environment(\.colorScheme, .dark)
    }

    @MainActor
    static func png(for snapshot: EmberSnapshot) -> Data? {
        let renderer = ImageRenderer(content: WallpaperContent(snapshot: snapshot))
        renderer.scale = 3
        return renderer.uiImage?.pngData()
    }
}

struct WallpaperView: View {
    @EnvironmentObject private var model: EmberModel
    @State private var image: UIImage?

    var body: some View {
        Form {
            if let image {
                Section {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 420)
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel(Text("Wallpaper preview"))
                    ShareLink("Save or share", item: Image(uiImage: image),
                              preview: SharePreview("Timeline wallpaper", image: Image(uiImage: image)))
                }
            }
            Section("Set it automatically") {
                Text("1. Open Shortcuts and make a new shortcut.")
                Text("2. Add \"Get Timeline Wallpaper\" from this app.")
                Text("3. Add \"Set Wallpaper Photo\" and choose Lock Screen.")
                Text("4. Run it after you start a fast.")
            }
            if model.startTime == nil {
                Text("Start a fast to see real times. This preview uses the current time.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Timeline wallpaper")
        .task {
            image = WallpaperContent.png(for: model.snapshot(at: .now)).flatMap(UIImage.init(data:))
        }
    }
}

struct TimelineWallpaperIntent: AppIntent {
    static var title: LocalizedStringResource = "Get Timeline Wallpaper"
    static var description = IntentDescription("A lock screen image showing when each phase begins.")

    enum Failure: Error, CustomLocalizedStringResourceConvertible {
        case locked, render

        var localizedStringResource: LocalizedStringResource {
            switch self {
            case .locked: return "Unlock Lifetime in the app to use this."
            case .render: return "The wallpaper could not be drawn."
            }
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        guard SharedStore.shared.isUnlocked else { throw Failure.locked }
        guard let data = WallpaperContent.png(for: .current()) else { throw Failure.render }
        return .result(value: IntentFile(data: data, filename: "ember-timeline.png", type: .png))
    }
}
