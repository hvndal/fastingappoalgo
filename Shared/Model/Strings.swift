import Foundation

extension FastingPhase {
    var title: String {
        switch self {
        case .fed: return String(localized: "FED")
        case .settling: return String(localized: "SETTLING")
        case .fatBurn: return String(localized: "FAT BURN")
        case .ketosis: return String(localized: "KETOSIS")
        case .deep: return String(localized: "DEEP")
        }
    }

    var subtitle: String {
        switch self {
        case .fed: return String(localized: "Digesting & refueled")
        case .settling: return String(localized: "Insulin & glucose calming")
        case .fatBurn: return String(localized: "Shifting toward stored fuel")
        case .ketosis: return String(localized: "Entering ketosis — if fasted cleanly")
        case .deep: return String(localized: "Extended fast — keep electrolytes steady")
        }
    }

    var spoken: String {
        switch self {
        case .fed: return String(localized: "still digesting")
        case .settling: return String(localized: "settling down")
        case .fatBurn: return String(localized: "shifting toward fat burn")
        case .ketosis: return String(localized: "entering ketosis, if fasted cleanly")
        case .deep: return String(localized: "in an extended fast")
        }
    }
}

enum EmberText {
    static var disclaimer: String { String(localized: "Estimates from elapsed time only. Not medical advice. Check with your doctor.") }
    static var idleTitle: String { String(localized: "RESTING") }
    static var idleSubtitle: String { String(localized: "Flip the switch after your last bite") }
    static var drySubtitle: String { String(localized: "Religious fast — no drink reminders") }
}

extension PresetGroup {
    var title: String {
        switch self {
        case .daily: return String(localized: "Daily")
        case .weekly: return String(localized: "Weekly")
        case .extended: return String(localized: "Extended")
        case .religious: return String(localized: "Religious")
        case .withFood: return String(localized: "With some food")
        case .custom: return String(localized: "Custom")
        }
    }
}

extension Preset {
    var name: String {
        switch id {
        case "open": return String(localized: "Open")
        case "12-12": return "12:12"
        case "14-10": return "14:10"
        case "16-8": return "16:8"
        case "18-6": return "18:6"
        case "20-4": return "20:4"
        case "omad": return "OMAD"
        case "early": return String(localized: "Early day")
        case "sunset": return String(localized: "Sunset to breakfast")
        case "eat-stop-eat": return "Eat-Stop-Eat"
        case "5-2": return "5:2"
        case "4-3": return "4:3"
        case "adf": return String(localized: "Alternate day")
        case "36h": return String(localized: "36h Reset")
        case "42h": return "42h"
        case "48h": return "48h"
        case "72h": return "72h"
        case "ramadan": return String(localized: "Ramadan")
        case "yom-kippur": return String(localized: "Yom Kippur")
        case "ekadashi": return String(localized: "Ekadashi")
        case "paryushan": return String(localized: "Paryushan")
        case "lent": return String(localized: "Lent")
        case "navratri": return String(localized: "Navratri")
        case "orthodox": return String(localized: "Orthodox fasts")
        case "fmd": return String(localized: "Fasting-mimicking")
        case "psmf": return String(localized: "Protein-sparing")
        case "fat-fast": return String(localized: "Fat fast")
        case "juice": return String(localized: "Juice fast")
        case "broth": return String(localized: "Bone broth fast")
        case "daniel": return String(localized: "Daniel fast")
        default: return String(localized: "Custom / Rolling")
        }
    }

    var blurb: String {
        switch id {
        case "open": return String(localized: "No target. The light just follows the clock.")
        case "12-12": return String(localized: "Twelve hours off food, mostly overnight.")
        case "14-10": return String(localized: "Fast 14 hours, eat within 10.")
        case "16-8": return String(localized: "Fast 16 hours, eat within 8.")
        case "18-6": return String(localized: "Fast 18 hours, eat within 6.")
        case "20-4": return String(localized: "Also called the Warrior pattern.")
        case "omad": return String(localized: "One meal a day, about 23 hours between meals.")
        case "early": return String(localized: "Finish eating mid-afternoon, then fast to morning.")
        case "sunset": return String(localized: "Stop at sunset, eat again at breakfast.")
        case "eat-stop-eat": return String(localized: "A 24 hour fast once or twice a week.")
        case "5-2": return String(localized: "Two lighter or fasting days each week.")
        case "4-3": return String(localized: "Three lighter or fasting days each week.")
        case "adf": return String(localized: "Fast every other day.")
        case "36h": return String(localized: "Dinner to breakfast, a day and a half later.")
        case "42h", "48h", "72h": return String(localized: "Extended fast. Talk to your doctor first.")
        case "ramadan": return String(localized: "Dawn to sunset. Change the start to match your day.")
        case "yom-kippur": return String(localized: "About 25 hours, from evening to nightfall.")
        case "ekadashi": return String(localized: "Observed twice a lunar month. Customs vary.")
        case "paryushan": return String(localized: "Jain observance. Customs vary widely.")
        case "lent": return String(localized: "Reduced meals or giving up a food. Customs vary.")
        case "navratri": return String(localized: "Nine nights, often with fruit, dairy and special foods.")
        case "orthodox": return String(localized: "Long seasons that limit certain foods.")
        case "fmd": return String(localized: "Several low-calorie, low-protein days. Get medical guidance.")
        case "psmf": return String(localized: "Very low calorie, mostly protein. Get medical guidance.")
        case "fat-fast": return String(localized: "Very low calorie, mostly fat. Get medical guidance.")
        case "juice": return String(localized: "Juice only. Sugary, so the phases here do not apply.")
        case "broth": return String(localized: "Broth gives some protein and salt.")
        case "daniel": return String(localized: "A plant-based religious fast.")
        default: return String(localized: "Pick your own target, 8 to 72 hours.")
        }
    }
}
