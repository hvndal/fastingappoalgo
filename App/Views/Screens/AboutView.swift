import SwiftUI

struct AboutView: View {
    @EnvironmentObject private var purchases: PurchaseManager

    private var appName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "EmberState"
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        ScreenScaffold(String(localized: "About")) {
            ScreenGlass(height: 180) {
                PixelGrid(rows: SpriteData.buddy[0]).frame(width: 90, height: 90)
                Text(verbatim: appName.uppercased())
                    .font(.emberPixel(32, bold: true, relativeTo: .largeTitle))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .foregroundStyle(Theme.glassText)
                Text("Version \(version)")
                    .font(.emberText(12, relativeTo: .caption))
                    .foregroundStyle(Theme.glassText)
            }
            card(String(localized: "Not a medical app"),
                 String(localized: "An ambient status light that estimates from the time since your last meal. Check with your doctor."))
            card(String(localized: "Stays on your phone"),
                 String(localized: "No account, no tracking, works offline. Location is used once to work out dawn and sunset times."))
            NavigationLink { SafetyView() } label: {
                ScreenRow(String(localized: "Safety notes"), detail: String(localized: "When to ask a doctor or stop")) {
                    ScreenChevron()
                }
            }
            .buttonStyle(.plain)
            if !purchases.isUnlocked {
                NavigationLink { UnlockView(restoresOnAppear: true) } label: {
                    ScreenRow(String(localized: "Restore Purchases"), detail: String(localized: "Get your unlock back")) {
                        ScreenChevron()
                    }
                }
                .buttonStyle(.plain)
            }
            NavigationLink { FontLicencesView() } label: {
                ScreenRow(String(localized: "Font licences"),
                          detail: String(localized: "Silkscreen, Instrument Sans, Sofia Sans")) {
                    ScreenChevron()
                }
            }
            .buttonStyle(.plain)
        }
    }

    private func card(_ title: String, _ text: String) -> some View {
        ScreenCard {
            Text(title)
                .font(.emberText(20, weight: .semibold, relativeTo: .title3))
                .accessibilityAddTraits(.isHeader)
            Text(text).font(.emberText(16))
        }
    }
}

/// The SIL Open Font Licences that ship beside the fonts.
struct FontLicencesView: View {
    private static let files = ["OFL-Silkscreen", "OFL-InstrumentSans", "OFL-SofiaSansExtraCondensed"]

    var body: some View {
        ScreenScaffold(String(localized: "Font licences")) {
            ForEach(Self.files, id: \.self) { file in
                if let url = Bundle.main.url(forResource: file, withExtension: "txt"),
                   let text = try? String(contentsOf: url, encoding: .utf8) {
                    ScreenCard {
                        Text(verbatim: text).font(.emberText(12, relativeTo: .caption))
                    }
                }
            }
        }
    }
}
