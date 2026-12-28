import SwiftUI

/// "I stopped eating earlier", and editing the start of a running timer. Making a fast of 24
/// hours or more shorter than that counts as ending it, so it needs a hold.
struct BackdateView: View {
    @EnvironmentObject private var model: EmberModel
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date.now.addingTimeInterval(-3600)
    @State private var confirming = false

    private static let quickHours = [1, 2, 4, 8]
    private static let furthestBack = 72 * 3600.0

    var body: some View {
        VStack(spacing: 0) {
            titleBar
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("When did you stop eating?")
                        .font(.emberDisplay(30, relativeTo: .title))
                        .accessibilityAddTraits(.isHeader)
                    quickPicks
                    DatePicker("Last bite", selection: $date, in: earliest...Date.now)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                    summary
                    confirmation
                }
                .frame(maxWidth: 560, alignment: .leading)
                .frame(maxWidth: .infinity)
                .padding(20)
            }
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.paper.ignoresSafeArea())
        .presentationDragIndicator(.visible)
        .onAppear { if let start = model.startTime { date = start } }
        .onChange(of: date) { _, _ in confirming = false }
    }

    /// Three days back, or further when the running timer already started before that.
    private var earliest: Date {
        min(Date.now.addingTimeInterval(-Self.furthestBack), model.startTime ?? .distantFuture)
    }

    private var titleBar: some View {
        ZStack {
            Text("Last bite")
                .font(.emberText(16, weight: .semibold))
                .accessibilityHidden(true)
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .background(Theme.card, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Close"))
                Spacer()
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private var quickPicks: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 8)], spacing: 8) {
            ForEach(Self.quickHours, id: \.self) { hours in
                let picked = abs(Date.now.timeIntervalSince(date) - Double(hours) * 3600) < 90
                Button {
                    date = Date.now.addingTimeInterval(-Double(hours) * 3600)
                } label: {
                    Text("\(hours)h ago")
                        .font(.emberText(16, weight: .semibold))
                        .foregroundStyle(picked ? Theme.onEmber : Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(picked ? Theme.ember : Theme.card, in: RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(picked ? Theme.onEmber : Theme.line, lineWidth: picked ? 2 : 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(picked ? .isSelected : [])
            }
        }
    }

    private var hoursAgo: Double { max(0, Date.now.timeIntervalSince(date)) / 3600 }

    private var summary: some View {
        let calendar = Calendar.current
        let day = calendar.isDateInToday(date) ? String(localized: "Today")
            : calendar.isDateInYesterday(date) ? String(localized: "Yesterday")
            : date.formatted(.dateTime.weekday(.abbreviated))
        let time = date.formatted(date: .omitted, time: .shortened)
        let ago = ReligiousTimes.duration(hours: hoursAgo)
        let dry = Presets.preset(id: model.selectedMode).isDry
        let phase = PhaseEngine.phase(elapsedHours: hoursAgo, heavyCarbs: model.heavyCarbs)
        return VStack(spacing: 4) {
            Text("\(day) \(time) · \(ago) ago")
                .font(.emberText(16, weight: .semibold))
            // An estimate of the stage, never a claim about the body. Dry fasts have none.
            if !dry {
                Text("Estimated stage: \(phase.title)")
                    .font(.emberText(14))
                    .foregroundStyle(Theme.muted)
            }
            if EndGuard.requiresConfirmation(elapsedHours: hoursAgo) {
                Text(EmberText.longFastWarning)
                    .font(.emberText(14, weight: .semibold))
                    .foregroundStyle(Theme.danger)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var confirmation: some View {
        if confirming {
            Text("This shortens a fast of 24 hours or more. Press and hold to change it.")
                .font(.emberText(14))
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
            HoldToConfirmButton(title: String(localized: "HOLD TO CHANGE"),
                                accessibilityTitle: String(localized: "Change the start time")) {
                model.backdate(to: date, confirmed: true)
                dismiss()
            }
        } else {
            Button("SET START TIME") {
                if model.backdate(to: date) {
                    Haptics.flip(on: true)
                    dismiss()
                } else {
                    confirming = true
                }
            }
            .buttonStyle(ScreenButtonStyle())
        }
    }
}
