import SwiftUI

/// The one-time unlock. It is only ever shown when the user opens it.
struct UnlockView: View {
    private let restoresOnAppear: Bool

    @EnvironmentObject private var purchases: PurchaseManager
    @Environment(\.dismiss) private var dismiss
    @State private var started = false

    init(restoresOnAppear: Bool = false) {
        self.restoresOnAppear = restoresOnAppear
    }

    private var features: [String] {
        [
            String(localized: "Live Activity on the Lock Screen"),
            String(localized: "Widgets and StandBy"),
            String(localized: "Siri, Control Center, Action button"),
            String(localized: "Timeline wallpaper"),
            String(localized: "Green screen skin"),
            String(localized: "Custom ping times"),
        ]
    }

    private var unlocked: Bool { purchases.isUnlocked }

    var body: some View {
        ScreenScaffold(unlocked ? String(localized: "Unlocked") : String(localized: "Unlock")) {
            notice
            ScreenGlass(height: 110) {
                PixelGrid(rows: SpriteData.buddy[0]).frame(width: 90, height: 90)
            }
            Text(headline)
                .font(.emberDisplay(30, relativeTo: .title))
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
                .contentTransition(.opacity)
                .animation(EmberMotion.fading, value: headline)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(features, id: \.self) { feature in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        if unlocked {
                            Image(systemName: "checkmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Theme.emberText)
                                .accessibilityLabel(Text("Unlocked"))
                        } else {
                            Rectangle().fill(Theme.ember).frame(width: 7, height: 7).accessibilityHidden(true)
                        }
                        Text(feature).font(.emberText(16))
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            if unlocked {
                SetUpWidgetsButton()
                Button("DONE") { dismiss() }
                    .buttonStyle(ScreenButtonStyle(primary: false))
            } else {
                locked
            }
        }
        .task {
            if purchases.product == nil { await purchases.load() }
            if restoresOnAppear && !started && !purchases.isUnlocked {
                started = true
                await purchases.restore()
            }
        }
        .onDisappear { purchases.clearResult() }
        // Haptics only, under the Haptics setting.
        .sensoryFeedback(trigger: purchases.isUnlocked) { was, now in
            !was && now && EmberMotion.hapticsEnabled ? .success : nil
        }
        .sensoryFeedback(trigger: purchases.status) { _, status in
            guard case .failed = status, !purchases.isUnlocked, EmberMotion.hapticsEnabled else { return nil }
            return .error
        }
    }

    private var headline: String {
        if unlocked {
            return purchases.status == .restored ? String(localized: "WELCOME BACK.")
                : String(localized: "UNLOCKED. THANK YOU.")
        }
        switch purchases.status {
        case .purchasing: return String(localized: "ASKING THE APP STORE")
        case .restoring: return String(localized: "LOOKING FOR IT")
        case .pending: return String(localized: "ALMOST THERE.")
        default: return String(localized: "PAY ONCE. KEEP IT.")
        }
    }

    @ViewBuilder
    private var notice: some View {
        switch purchases.status {
        case .pending where !unlocked:
            card(String(localized: "Waiting for approval"),
                 String(localized: "Your purchase needs an OK first. It unlocks by itself once approved."))
        case .failed(let reason) where !unlocked:
            card(String(localized: "Purchase didn’t finish"), reason, isError: true)
        case .restored where unlocked:
            card(String(localized: "Purchase restored"),
                 String(localized: "Everything is unlocked for this Apple Account."))
        case .nothingToRestore where !unlocked:
            card(String(localized: "Nothing to restore"),
                 String(localized: "No purchase was found for this Apple Account."))
        default:
            EmptyView()
        }
    }

    private func card(_ title: String, _ text: String, isError: Bool = false) -> some View {
        ScreenCard(border: isError ? Theme.danger : Theme.ember, borderWidth: 2) {
            Text(title)
                .font(.emberText(20, weight: .semibold, relativeTo: .title3))
                .accessibilityAddTraits(.isHeader)
            Text(text).font(.emberText(16))
        }
        .screenFadeIn()
    }

    @ViewBuilder
    private var locked: some View {
        ScreenCaption(text: String(localized: "Free for everyone: the timer, phases, every style, religious times, backdating, reminders, safety notes, buddy and sounds."))
        Button {
            Task { await purchases.purchase() }
        } label: {
            buyLabel
        }
        .buttonStyle(ScreenButtonStyle())
        .disabled(purchases.isWorking || purchases.status == .pending)
        Button {
            Task { await purchases.restore() }
        } label: {
            if purchases.status == .restoring {
                Text("RESTORING…")
            } else {
                Text("RESTORE PURCHASES")
            }
        }
        .buttonStyle(ScreenButtonStyle(primary: false))
        .disabled(purchases.isWorking)
        ScreenCaption(text: String(localized: "One-time purchase. No subscription."))
    }

    @ViewBuilder
    private var buyLabel: some View {
        switch purchases.status {
        case .purchasing: Text("PURCHASING…")
        case .pending: Text("PENDING")
        case .failed: Text("TRY AGAIN")
        default:
            if let price = purchases.product?.displayPrice {
                Text("UNLOCK · \(price)")
            } else {
                Text("UNLOCK")
            }
        }
    }
}

/// "Set up widgets", shown once unlocked. A sheet, so it works wherever the unlock screen is.
private struct SetUpWidgetsButton: View {
    @State private var showsWidgets = false

    var body: some View {
        Button("SET UP WIDGETS") { showsWidgets = true }
            .buttonStyle(ScreenButtonStyle())
            .sheet(isPresented: $showsWidgets) { WidgetHelpView() }
    }
}
