import SwiftUI

/// Below the home screen, on the earth: links, warnings and the notes that go with the times.
struct NotesView: View {
    let snapshot: EmberSnapshot

    @EnvironmentObject private var model: WatchModel

    private var mode: ReligiousMode? { ReligiousMode(presetID: snapshot.preset.id) }

    var body: some View {
        VStack(spacing: 10) {
            links
            status
            if snapshot.preset.group == .religious { religiousNotes }
            estimateNotes
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(Theme.cream)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 36)
        .background(Theme.earth)
    }

    @ViewBuilder
    private var links: some View {
        // A window fast counts from the window, so an earlier start would change nothing.
        if snapshot.religious?.open == nil {
            link(String(localized: "Stopped earlier?")) { model.showBackdate() }
        }
        if snapshot.isDryFasting {
            link(String(localized: "Feeling unwell?")) { model.screen = .unwell }
        }
    }

    private func link(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.emberText(15, weight: .semibold))
                .underline()
                .foregroundStyle(Theme.gold)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var status: some View {
        if let warning = snapshot.warning {
            Text(warning)
                .font(.emberText(15, weight: .semibold))
                .foregroundStyle(Theme.askRed)
        } else if snapshot.requiresEndConfirmation && !snapshot.isDry {
            Text(EmberText.longFastWarning)
                .font(.emberText(15))
                .foregroundStyle(Theme.askRed)
        }
        if let line = snapshot.watchStageLine {
            Text(line).font(.emberText(15))
        }
    }

    @ViewBuilder
    private var religiousNotes: some View {
        heading(String(localized: "GOOD TO KNOW"))
        if let times {
            Text(times).font(.emberText(14, weight: .semibold))
        }
        Text(EmberText.confirmTimes).font(.emberText(14))
        Text(EmberText.exemptions).font(.emberText(14))
    }

    /// The window that matters now, with its town.
    private var times: String? {
        guard let mode else { return nil }
        guard let window = snapshot.religious?.current ?? snapshot.religious?.next else {
            return snapshot.religiousSettings.place == nil
                ? String(localized: "Pick a city on your iPhone to see times.")
                : String(localized: "Sun times could not be worked out here.")
        }
        let later = window.start.timeIntervalSince(snapshot.now) > 12 * 3600
        let start = snapshot.clock(window.start, weekday: later)
        let end = snapshot.clock(window.end)
        let line: String
        switch mode {
        case .ramadan: line = String(localized: "Dawn \(start) · Sunset \(end)")
        case .jewish: line = String(localized: "Begins \(start) · Ends \(end)")
        case .custom: line = String(localized: "From \(start) to \(end)")
        }
        guard let city = snapshot.religiousSettings.place?.name else { return line }
        return "\(line)\n\(city)"
    }

    @ViewBuilder
    private var estimateNotes: some View {
        heading(String(localized: "ESTIMATES"))
        Text("Estimated windows from elapsed time.").font(.emberText(14))
        Text("Not medical advice. Check with your doctor.").font(.emberText(14))
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .font(.emberPixel(11, bold: true))
            .foregroundStyle(Theme.ember)
            .padding(.top, 8)
            .accessibilityAddTraits(.isHeader)
    }
}
