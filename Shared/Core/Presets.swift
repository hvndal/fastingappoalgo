import Foundation

public enum PresetGroup: String, CaseIterable, Codable, Sendable {
    case daily, weekly, extended, religious, withFood, custom
}

/// A fasting style. Targets are labels only and never stop or block the timer.
public struct Preset: Identifiable, Equatable, Sendable {
    public let id: String
    public let group: PresetGroup
    public let targetHours: Int?
    /// Commonly observed without water, so drink and salt pings stay off.
    public let isDry: Bool
    /// Includes food, so the elapsed-time phases do not apply.
    public let isInfoOnly: Bool

    init(_ id: String, _ group: PresetGroup, _ targetHours: Int? = nil, dry: Bool = false, info: Bool = false) {
        self.id = id
        self.group = group
        self.targetHours = targetHours
        self.isDry = dry
        self.isInfoOnly = info
    }

    /// Longer than a day: the app asks the user to check with a doctor first.
    public var needsDoctorConfirmation: Bool { (targetHours ?? 0) > 24 && !isDry }

    /// The same style with the dry rule switched, for a custom window that allows water.
    public func dry(_ isDry: Bool) -> Preset {
        Preset(id, group, targetHours, dry: isDry, info: isInfoOnly)
    }
}

public enum Presets {
    public static let customHoursRange = 8...72
    public static let customID = "custom"
    public static let openID = "open"

    public static let all: [Preset] = [
        Preset(openID, .daily),
        Preset("12-12", .daily, 12), Preset("14-10", .daily, 14), Preset("16-8", .daily, 16),
        Preset("18-6", .daily, 18), Preset("20-4", .daily, 20), Preset("omad", .daily, 23),
        Preset("early", .daily, 16), Preset("sunset", .daily, 13),
        Preset("eat-stop-eat", .weekly, 24), Preset("5-2", .weekly, 24), Preset("4-3", .weekly, 24),
        Preset("adf", .weekly, 36), Preset("36h", .weekly, 36),
        Preset("42h", .extended, 42), Preset("48h", .extended, 48), Preset("72h", .extended, 72),
        Preset("ramadan", .religious, 14, dry: true), Preset("yom-kippur", .religious, 25, dry: true),
        Preset("ekadashi", .religious, 24, dry: true), Preset("paryushan", .religious, 24, dry: true),
        Preset(ReligiousMode.jewishFastsID, .religious, dry: true),
        Preset(ReligiousMode.customWindowID, .religious, dry: true),
        Preset("lent", .religious, info: true), Preset("navratri", .religious, info: true),
        Preset("orthodox", .religious, info: true),
        Preset("fmd", .withFood, info: true), Preset("psmf", .withFood, info: true),
        Preset("fat-fast", .withFood, info: true), Preset("juice", .withFood, info: true),
        Preset("broth", .withFood, info: true), Preset("daniel", .withFood, info: true),
        Preset(customID, .custom),
    ]

    public static func preset(id: String) -> Preset {
        all.first { $0.id == id } ?? all[0]
    }

    public static func targetHours(id: String, customHours: Int) -> Int? {
        id == customID
            ? min(max(customHours, customHoursRange.lowerBound), customHoursRange.upperBound)
            : preset(id: id).targetHours
    }
}
