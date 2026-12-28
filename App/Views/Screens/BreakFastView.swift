import SwiftUI

/// How to eat again after a long fast (36 hours or more).
struct BreakFastView: View {
    private let elapsedHours: Double
    private let onDone: (() -> Void)?

    @EnvironmentObject private var model: EmberModel
    @Environment(\.dismiss) private var dismiss

    /// `onDone` is called by "Done". Without it the screen dismisses itself.
    init(elapsedHours: Double, onDone: (() -> Void)? = nil) {
        self.elapsedHours = elapsedHours
        self.onDone = onDone
    }

    private struct Food: Identifiable {
        let name: String
        let rows: [String]
        var isDrink = false
        var id: String { name }
    }

    private var foods: [Food] {
        [
            Food(name: String(localized: "Eggs"), rows: SpriteData.boiledEgg[0]),
            Food(name: String(localized: "Soup"), rows: SpriteData.soupPot[0]),
            Food(name: String(localized: "Bread"), rows: SpriteData.breadLoaf[0]),
            Food(name: String(localized: "Water"), rows: SpriteData.waterGlass[0], isDrink: true),
            Food(name: String(localized: "Apple"), rows: SpriteData.appleAndHoney[0]),
            Food(name: String(localized: "Dates"), rows: SpriteData.dates[0]),
            Food(name: String(localized: "Broth"), rows: SpriteData.brothBowl[0], isDrink: true),
            Food(name: String(localized: "A plate"), rows: SpriteData.forkAndSpoon[0]),
        ]
    }

    var body: some View {
        // No drink pictures or prompts while a dry window is still open.
        let drinks = model.snapshot(at: .now).allowsDrinkPrompts
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ScreenEyebrow(after, color: Theme.ink)
                HStack(alignment: .center) {
                    Text("START\nLIGHT")
                        .font(.emberDisplay(96))
                        .foregroundStyle(Theme.emberText)
                        .minimumScaleFactor(0.5)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    PixelGrid(rows: drinks ? SpriteData.brothBowl[0] : SpriteData.boiledEgg[0])
                        .frame(width: 130, height: 130)
                }
                Theme.ink.frame(height: 2)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                    ForEach(foods.filter { drinks || !$0.isDrink }) { food in
                        tile(food)
                    }
                }
                steps(drinks: drinks)
                if elapsedHours >= StageCopy.supervisionHour {
                    Text("After a fast this long, eating again can need medical care. Check with a doctor.")
                        .font(.emberText(14, weight: .semibold))
                        .foregroundStyle(Theme.danger)
                }
                Text("Faint, confused, weak or chest pain? Get help.")
                    .font(.emberText(14))
                    .foregroundStyle(Theme.danger)
                    .frame(maxWidth: .infinity)
                Button("DONE") {
                    if let onDone { onDone() } else { dismiss() }
                }
                .buttonStyle(ScreenButtonStyle())
                ScreenCaption()
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.paper.ignoresSafeArea())
    }

    private var after: String {
        let minutes = Int(elapsedHours * 60)
        return String(localized: "AFTER \(minutes / 60)H \(minutes % 60)M")
    }

    private func tile(_ food: Food) -> some View {
        VStack(spacing: 4) {
            PixelGrid(rows: food.rows).frame(width: 56, height: 56)
            Text(food.name)
                .font(.emberText(14, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .combine)
    }

    private func steps(drinks: Bool) -> some View {
        var steps: [(String, String)] = [
            (String(localized: "Then something small"), String(localized: "Eggs, soup or a little bread.")),
            (String(localized: "Then a normal meal"), String(localized: "See how you feel before a heavy one.")),
        ]
        if drinks {
            steps.insert((String(localized: "Sip first"), String(localized: "Broth or water, slowly.")), at: 0)
        } else {
            steps[0] = (String(localized: "Something small first"),
                        String(localized: "Eggs, soup or a little bread."))
        }
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                ScreenStep(number: index + 1, title: step.0, detail: step.1)
            }
        }
    }
}
