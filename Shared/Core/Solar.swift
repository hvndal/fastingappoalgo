import Foundation

public struct Coordinate: Codable, Equatable, Sendable {
    public var latitude: Double
    public var longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}

/// Sun times computed on device (NOAA solar equations), so no network is needed.
public enum Solar {
    /// Zenith of the sun's centre at sunrise and sunset, allowing for refraction.
    public static let horizonZenith = 90.833

    public enum Edge: Sendable { case rising, setting }

    /// The moment the sun crosses `zenith` on the civil day containing `day` in `calendar`.
    /// Returns nil where the sun never reaches that angle, as happens at high latitudes.
    public static func time(on day: Date, at place: Coordinate, zenith: Double, edge: Edge,
                            calendar: Calendar) -> Date? {
        let parts = calendar.dateComponents([.year, .month, .day], from: day)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let midnight = utc.date(from: DateComponents(year: parts.year, month: parts.month, day: parts.day))
        else { return nil }

        func rad(_ d: Double) -> Double { d * .pi / 180 }
        func deg(_ r: Double) -> Double { r * 180 / .pi }

        // Where the clocks are on the far side of the date line from the sun (Samoa, Tonga),
        // noon counted from UTC midnight lands on the next civil day, so move it back.
        let noonOnClock = 720 - 4 * place.longitude
            + Double(calendar.timeZone.secondsFromGMT(for: midnight)) / 60
        let dayShift = (noonOnClock / 1440).rounded(.down) * 1440

        // First guess local solar noon, then refine with the sun's position at the result.
        var minutes = 720 - 4 * place.longitude - dayShift
        for _ in 0..<3 {
            let julian = midnight.timeIntervalSince1970 / 86400 + 2440587.5 + minutes / 1440
            let t = (julian - 2451545) / 36525
            let meanLong = (280.46646 + t * (36000.76983 + t * 0.0003032)).truncatingRemainder(dividingBy: 360)
            let meanAnomaly = 357.52911 + t * (35999.05029 - 0.0001537 * t)
            let eccentricity = 0.016708634 - t * (0.000042037 + 0.0000001267 * t)
            let centre = sin(rad(meanAnomaly)) * (1.914602 - t * (0.004817 + 0.000014 * t))
                + sin(rad(2 * meanAnomaly)) * (0.019993 - 0.000101 * t)
                + sin(rad(3 * meanAnomaly)) * 0.000289
            let omega = 125.04 - 1934.136 * t
            let apparent = meanLong + centre - 0.00569 - 0.00478 * sin(rad(omega))
            let obliquity = 23 + (26 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60) / 60
                + 0.00256 * cos(rad(omega))
            let declination = asin(sin(rad(obliquity)) * sin(rad(apparent)))
            let y = pow(tan(rad(obliquity) / 2), 2)
            let equationOfTime = 4 * deg(
                y * sin(2 * rad(meanLong)) - 2 * eccentricity * sin(rad(meanAnomaly))
                    + 4 * eccentricity * y * sin(rad(meanAnomaly)) * cos(2 * rad(meanLong))
                    - 0.5 * y * y * sin(4 * rad(meanLong))
                    - 1.25 * eccentricity * eccentricity * sin(2 * rad(meanAnomaly)))
            let cosHour = cos(rad(zenith)) / (cos(rad(place.latitude)) * cos(declination))
                - tan(rad(place.latitude)) * tan(declination)
            guard cosHour >= -1, cosHour <= 1 else { return nil }
            let hourAngle = deg(acos(cosHour))
            minutes = 720 - 4 * (place.longitude + (edge == .rising ? hourAngle : -hourAngle))
                - equationOfTime - dayShift
        }
        return midnight.addingTimeInterval(minutes * 60)
    }
}
