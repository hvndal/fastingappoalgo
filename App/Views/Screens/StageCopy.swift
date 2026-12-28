import Foundation

/// The checked wording for each stretch of a food fast (Figma page 07). Dry fasts never use it.
/// Change these only against the sources they cite.
enum StageCopy: Int, CaseIterable, Identifiable {
    case fed, settling, fatBurn, ketosis, deep, supervision, end

    /// From this hour the app asks for medical supervision.
    static let supervisionHour = 48.0

    var id: Int { rawValue }

    /// Past 24 hours the caution text applies whatever the last meal was, so a carb-heavy
    /// meal never delays it.
    static func current(elapsedHours: Double, heavyCarbs: Bool) -> StageCopy {
        if elapsedHours >= ReminderPlan.stopHour { return .end }
        if elapsedHours >= supervisionHour { return .supervision }
        if EndGuard.requiresConfirmation(elapsedHours: elapsedHours) { return .deep }
        switch PhaseEngine.phase(elapsedHours: elapsedHours, heavyCarbs: heavyCarbs) {
        case .fed: return .fed
        case .settling: return .settling
        case .fatBurn: return .fatBurn
        case .ketosis: return .ketosis
        case .deep: return .deep
        }
    }

    var phase: FastingPhase {
        switch self {
        case .fed: return .fed
        case .settling: return .settling
        case .fatBurn: return .fatBurn
        case .ketosis: return .ketosis
        case .deep, .supervision, .end: return .deep
        }
    }

    /// Whole hours this stretch covers. The end card has no end.
    func hours(heavyCarbs: Bool) -> Range<Int> {
        func start(_ phase: FastingPhase) -> Int {
            Int(PhaseEngine.startHour(of: phase, heavyCarbs: heavyCarbs))
        }
        let caution = Int(EndGuard.confirmationHours)
        let supervised = Int(Self.supervisionHour)
        let stop = Int(ReminderPlan.stopHour)
        switch self {
        case .fed: return 0..<start(.settling)
        case .settling: return start(.settling)..<start(.fatBurn)
        case .fatBurn: return start(.fatBurn)..<start(.ketosis)
        case .ketosis: return start(.ketosis)..<caution
        case .deep: return caution..<supervised
        case .supervision: return supervised..<stop
        case .end: return stop..<stop
        }
    }

    func rangeLabel(heavyCarbs: Bool) -> String {
        let range = hours(heavyCarbs: heavyCarbs)
        switch self {
        case .deep: return String(localized: "\(range.lowerBound) TO \(range.upperBound)H · CAUTION")
        case .supervision:
            return String(localized: "\(range.lowerBound) TO \(range.upperBound)H · MEDICAL SUPERVISION")
        case .end: return String(localized: "\(range.lowerBound)H · END YOUR FAST")
        default: return String(localized: "\(range.lowerBound) TO \(range.upperBound)H")
        }
    }

    var isCaution: Bool { rawValue >= StageCopy.deep.rawValue }

    var headline: String {
        switch self {
        case .fed: return String(localized: "FED: Digesting your meal")
        case .settling: return String(localized: "SETTLING: Running on stores")
        case .fatBurn: return String(localized: "FAT BURN: Using more fat")
        case .ketosis: return String(localized: "KETOSIS: Ketones usually rising")
        case .deep: return String(localized: "DEEP: Liver stores running low")
        case .supervision: return String(localized: "DEEP: Medical supervision needed")
        case .end: return String(localized: "End your fast")
        }
    }

    var body: String {
        switch self {
        case .fed:
            return String(localized: "Your body is usually digesting and absorbing food. Blood sugar and insulin rise, then come back down, and some of that fuel is stored for later.")
        case .settling:
            return String(localized: "Digestion is winding down. Insulin usually drifts lower, and the liver releases stored sugar and makes some new sugar to keep blood sugar steady. This is much like an ordinary overnight fast.")
        case .fatBurn:
            return String(localized: "Your body is usually relying more on fat as the liver's sugar store runs down. The change is gradual, and using fat for fuel does not by itself mean you are losing body fat. At any hour, if you feel faint, confused or very unwell, end your fast and get medical help.")
        case .ketosis:
            return String(localized: "Your liver is usually making more ketones. Some people reach light ketosis around now, others earlier or later, and a timer cannot tell whether you have. You do not need to reach it. For fainting, confusion, or a racing or irregular heartbeat, stop fasting and get emergency help.")
        case .deep:
            return String(localized: "Do not fast this long without checking with a doctor first. The liver's sugar store is largely used up, so your body makes more sugar itself, partly by breaking down protein including muscle, and uses more fat and ketones. Stop and get medical help if you faint, feel confused, stay dizzy or notice an irregular heartbeat.")
        case .supervision:
            return String(localized: "This app does not recommend fasting this long. End your fast unless a doctor is supervising it. Ketones are usually higher and the body starts to spare protein, but fluid and mineral problems can become serious, and eating again can need medical care. Get emergency help for fainting, confusion, a racing or irregular heartbeat, or severe weakness.")
        case .end:
            return String(localized: "End your fast and seek medical advice. There is no further stage.")
        }
    }

    var howSure: String? {
        switch self {
        case .fed:
            return String(localized: "How sure: Good for the general pattern. Timing varies with meal size and content.")
        case .settling:
            return String(localized: "How sure: Good for the general pattern. The exact hour varies.")
        case .fatBurn:
            return String(localized: "How sure: Moderate. The direction is well supported, but timing varies a lot between people.")
        case .ketosis:
            return String(localized: "How sure: Low to moderate. One small study of 20 healthy adults averaged about 21 hours; a review puts the broader shift at about 12 to 36 hours.")
        case .deep:
            return String(localized: "How sure: Moderate for the general pattern, from small studies. Low for any one person's timing.")
        case .supervision:
            return String(localized: "How sure: Low to moderate. Human data are limited and mostly from small or supervised studies.")
        case .end: return nil
        }
    }

    var source: (label: String, url: URL)? {
        let label: String
        switch self {
        case .ketosis: label = "pubmed.ncbi.nlm.nih.gov/33731648"
        case .end: return nil
        default: label = "pmc.ncbi.nlm.nih.gov/articles/PMC8839160"
        }
        return URL(string: "https://" + label).map { (label, $0) }
    }
}
