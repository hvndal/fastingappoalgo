import SwiftUI

/// Shows the health notes before a first religious fast, then asks for a place when one is
/// needed, then the screen itself.
struct ReligiousGate<Content: View>: View {
    let needsHealthCheck: Bool
    let needsPlace: Bool
    let placeDone: () -> Void
    let content: () -> Content

    @EnvironmentObject private var model: EmberModel
    @AppStorage("religiousHealthAcknowledged", store: UserDefaults(suiteName: SharedStore.appGroupID))
    private var acknowledged = false

    init(needsHealthCheck: Bool, needsPlace: Bool, placeDone: @escaping () -> Void,
         @ViewBuilder content: @escaping () -> Content) {
        self.needsHealthCheck = needsHealthCheck
        self.needsPlace = needsPlace
        self.placeDone = placeDone
        self.content = content
    }

    var body: some View {
        if needsHealthCheck && !acknowledged {
            ReligiousHealthView { acknowledged = true }
        } else if needsPlace && model.religious.place == nil {
            ReligiousLocationView(done: placeDone)
        } else {
            content()
        }
    }
}

struct ReligiousHealthView: View {
    let accept: () -> Void

    var body: some View {
        ReligiousScreen(title: String(localized: "Before you start"), spacing: 12) {
            ReligiousHeadline(String(localized: "HEALTH COMES FIRST"), size: 40)
            ReligiousCard(title: String(localized: "You may be exempt"),
                          text: String(localized: "Many traditions exempt people who are ill, pregnant or nursing, and others too."))
            ReligiousDoctorCard()
            ReligiousCard(title: String(localized: "Confirm with your community"),
                          text: String(localized: "Times are estimates. Your mosque, rabbi or community has the final say."))
        } bottom: {
            ReligiousButton(title: String(localized: "I UNDERSTAND"), action: accept)
        }
    }
}

struct ReligiousDoctorCard: View {
    var body: some View {
        ReligiousCard(title: String(localized: "Ask a doctor first"), isWarning: true) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Before fasting, if you:")
                ForEach(EmberText.doctorFirst, id: \.self) { item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(verbatim: "•").accessibilityHidden(true)
                        Text(item)
                    }
                }
                Text(EmberText.doNotFast)
                    .fontWeight(.semibold)
                    .padding(.top, 4)
            }
        }
    }
}

struct ReligiousOtherTraditionsView: View {
    var body: some View {
        ReligiousScreen(title: String(localized: "Other traditions")) {
            ReligiousNote(String(localized: "Rules vary by family and community. Read a little, then set your own times."))
            ForEach(ReligiousTradition.allCases, id: \.self) { tradition in
                NavigationLink(value: ReligiousRoute.tradition(tradition)) {
                    ReligiousRow(title: tradition.name, subtitle: tradition.summary,
                                 icon: tradition.sprite, trailing: .chevron)
                }
                .buttonStyle(.plain)
            }
            NavigationLink(value: ReligiousRoute.custom) {
                ReligiousRow(title: String(localized: "Custom window"),
                             subtitle: String(localized: "Pick your own start and end"),
                             icon: SpriteData.sunset, trailing: .chevron)
            }
            .buttonStyle(.plain)
        }
    }
}

struct ReligiousTraditionView: View {
    let tradition: ReligiousTradition

    var body: some View {
        ReligiousScreen(title: tradition.name) {
            ReligiousPixelWindow(frames: tradition.sprite)
            ReligiousHeadline(tradition.headline)
            Text(tradition.story)
                .font(.emberText(16, relativeTo: .body))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            ReligiousCard(title: tradition.cardTitle, isWarning: tradition.cardIsWarning,
                          text: tradition.cardText)
        } bottom: {
            NavigationLink(value: ReligiousRoute.custom) {
                ReligiousButtonLabel(title: String(localized: "SET A CUSTOM WINDOW"))
            }
            .buttonStyle(ReligiousPressStyle())
        }
    }
}

struct ReligiousAboutView: View {
    private var points: [String] {
        [
            String(localized: "Dawn, sunset and nightfall come from your place and the date."),
            String(localized: "Dawn follows the method you pick. No internet needed."),
            String(localized: "Your mosque, rabbi or community has the final say."),
            EmberText.exemptions,
        ]
    }

    var body: some View {
        ReligiousScreen(title: String(localized: "About these times"), spacing: 12) {
            ReligiousHeadline(String(localized: "WORKED OUT ON YOUR PHONE"))
            ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                ReligiousNumberedRow(number: index + 1, text: point, fill: Theme.ink, numberColor: Theme.paper)
            }
            ReligiousDoctorCard()
        }
    }
}
