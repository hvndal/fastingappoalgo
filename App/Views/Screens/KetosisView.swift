import SwiftUI

/// What ketosis is, and what it is not. Works pushed or presented as a sheet.
struct KetosisView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    ScreenArtTile(rows: SpriteData.ketosis[0], size: 56)
                    Text("What is ketosis?")
                        .font(.emberDisplay(30, relativeTo: .title))
                        .accessibilityAddTraits(.isHeader)
                }
                Text("Ketosis is when, with little sugar coming in, your body breaks down more fat and the liver turns some of it into ketones that the brain and other organs can use as fuel. It builds gradually, a timer cannot detect it, and it is not proof of fat loss or better health.")
                    .font(.emberText(16))
                ScreenWarningCard(
                    title: String(localized: "NOT THE SAME THING"),
                    text: String(localized: "It is different from ketoacidosis, an emergency in which acid builds up in the blood. Ketoacidosis is best known in diabetes but can also happen without it, for example during breastfeeding, with heavy alcohol use, or with SGLT2 medicines (such as empagliflozin, also prescribed for heart failure and kidney disease). Nausea, vomiting, stomach pain, unusual tiredness or trouble breathing need urgent medical help."),
                    eyebrow: true)
                if let howSure = StageCopy.ketosis.howSure {
                    Text(howSure)
                        .font(.emberText(12, relativeTo: .caption))
                        .foregroundStyle(Theme.muted)
                }
                SourceLink(stage: .ketosis)
                Button("GOT IT") { dismiss() }
                    .buttonStyle(ScreenButtonStyle())
                ScreenCaption()
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.vertical, 24)
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.paper.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}
