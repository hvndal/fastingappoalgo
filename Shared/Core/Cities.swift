import Foundation

/// Cities shipped with the app, so a place can be picked with no network and no location permission.
public enum Cities {
    private static func city(_ name: String, _ region: String, _ latitude: Double, _ longitude: Double,
                             _ zone: String) -> Place {
        Place(name: name, regionCode: region,
              coordinate: Coordinate(latitude: latitude, longitude: longitude), timeZoneID: zone)
    }

    /// Shown before anything is typed.
    public static var suggested: [Place] {
        ["Cairo", "Jakarta", "Karachi", "London", "New York", "Tel Aviv", "Toronto"]
            .compactMap { name in all.first { $0.name == name } }
    }

    /// Ignores case and accents; names that begin with the query come first.
    public static func search(_ query: String) -> [Place] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return suggested }
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        let starts = all.filter { $0.name.range(of: query, options: options.union(.anchored)) != nil }
        let contains = all.filter { !starts.contains($0) && $0.name.range(of: query, options: options) != nil }
        return starts + contains
    }

    public static let all: [Place] = [
        city("Abu Dhabi", "AE", 24.45, 54.38, "Asia/Dubai"),
        city("Abuja", "NG", 9.06, 7.49, "Africa/Lagos"),
        city("Accra", "GH", 5.60, -0.19, "Africa/Accra"),
        city("Addis Ababa", "ET", 9.01, 38.75, "Africa/Addis_Ababa"),
        city("Ahmedabad", "IN", 23.02, 72.57, "Asia/Kolkata"),
        city("Alexandria", "EG", 31.20, 29.92, "Africa/Cairo"),
        city("Algiers", "DZ", 36.75, 3.06, "Africa/Algiers"),
        city("Amman", "JO", 31.95, 35.93, "Asia/Amman"),
        city("Amsterdam", "NL", 52.37, 4.90, "Europe/Amsterdam"),
        city("Ankara", "TR", 39.93, 32.86, "Europe/Istanbul"),
        city("Antwerp", "BE", 51.22, 4.40, "Europe/Brussels"),
        city("Athens", "GR", 37.98, 23.73, "Europe/Athens"),
        city("Atlanta", "US", 33.75, -84.39, "America/New_York"),
        city("Auckland", "NZ", -36.85, 174.76, "Pacific/Auckland"),
        city("Baghdad", "IQ", 33.31, 44.36, "Asia/Baghdad"),
        city("Bandung", "ID", -6.92, 107.61, "Asia/Jakarta"),
        city("Bangkok", "TH", 13.76, 100.50, "Asia/Bangkok"),
        city("Beijing", "CN", 39.90, 116.40, "Asia/Shanghai"),
        city("Beirut", "LB", 33.89, 35.50, "Asia/Beirut"),
        city("Bengaluru", "IN", 12.97, 77.59, "Asia/Kolkata"),
        city("Berlin", "DE", 52.52, 13.41, "Europe/Berlin"),
        city("Birmingham", "GB", 52.49, -1.89, "Europe/London"),
        city("Boston", "US", 42.36, -71.06, "America/New_York"),
        city("Brussels", "BE", 50.85, 4.35, "Europe/Brussels"),
        city("Buenos Aires", "AR", -34.60, -58.38, "America/Argentina/Buenos_Aires"),
        city("Cairo", "EG", 30.04, 31.24, "Africa/Cairo"),
        city("Cape Town", "ZA", -33.92, 18.42, "Africa/Johannesburg"),
        city("Casablanca", "MA", 33.57, -7.59, "Africa/Casablanca"),
        city("Chennai", "IN", 13.08, 80.27, "Asia/Kolkata"),
        city("Chicago", "US", 41.88, -87.63, "America/Chicago"),
        city("Chittagong", "BD", 22.36, 91.78, "Asia/Dhaka"),
        city("Dakar", "SN", 14.72, -17.47, "Africa/Dakar"),
        city("Dallas", "US", 32.78, -96.80, "America/Chicago"),
        city("Dar es Salaam", "TZ", -6.79, 39.21, "Africa/Dar_es_Salaam"),
        city("Delhi", "IN", 28.61, 77.21, "Asia/Kolkata"),
        city("Denver", "US", 39.74, -104.99, "America/Denver"),
        city("Detroit", "US", 42.33, -83.05, "America/Detroit"),
        city("Dhaka", "BD", 23.81, 90.41, "Asia/Dhaka"),
        city("Doha", "QA", 25.29, 51.53, "Asia/Qatar"),
        city("Dubai", "AE", 25.20, 55.27, "Asia/Dubai"),
        city("Frankfurt", "DE", 50.11, 8.68, "Europe/Berlin"),
        city("Haifa", "IL", 32.79, 34.99, "Asia/Jerusalem"),
        city("Hong Kong", "HK", 22.32, 114.17, "Asia/Hong_Kong"),
        city("Houston", "US", 29.76, -95.37, "America/Chicago"),
        city("Hyderabad", "IN", 17.39, 78.49, "Asia/Kolkata"),
        city("Islamabad", "PK", 33.68, 73.05, "Asia/Karachi"),
        city("Istanbul", "TR", 41.01, 28.98, "Europe/Istanbul"),
        city("Jakarta", "ID", -6.21, 106.85, "Asia/Jakarta"),
        city("Jeddah", "SA", 21.49, 39.19, "Asia/Riyadh"),
        city("Jerusalem", "IL", 31.78, 35.22, "Asia/Jerusalem"),
        city("Johannesburg", "ZA", -26.20, 28.05, "Africa/Johannesburg"),
        city("Kabul", "AF", 34.56, 69.21, "Asia/Kabul"),
        city("Kano", "NG", 12.00, 8.52, "Africa/Lagos"),
        city("Karachi", "PK", 24.86, 67.01, "Asia/Karachi"),
        city("Khartoum", "SD", 15.50, 32.56, "Africa/Khartoum"),
        city("Kolkata", "IN", 22.57, 88.36, "Asia/Kolkata"),
        city("Kuala Lumpur", "MY", 3.14, 101.69, "Asia/Kuala_Lumpur"),
        city("Kuwait City", "KW", 29.38, 47.99, "Asia/Kuwait"),
        city("Lagos", "NG", 6.52, 3.38, "Africa/Lagos"),
        city("Lahore", "PK", 31.55, 74.34, "Asia/Karachi"),
        city("London", "GB", 51.51, -0.13, "Europe/London"),
        city("Los Angeles", "US", 34.05, -118.24, "America/Los_Angeles"),
        city("Madrid", "ES", 40.42, -3.70, "Europe/Madrid"),
        city("Manchester", "GB", 53.48, -2.24, "Europe/London"),
        city("Manila", "PH", 14.60, 120.98, "Asia/Manila"),
        city("Mecca", "SA", 21.42, 39.83, "Asia/Riyadh"),
        city("Medina", "SA", 24.47, 39.61, "Asia/Riyadh"),
        city("Melbourne", "AU", -37.81, 144.96, "Australia/Melbourne"),
        city("Mexico City", "MX", 19.43, -99.13, "America/Mexico_City"),
        city("Miami", "US", 25.76, -80.19, "America/New_York"),
        city("Montreal", "CA", 45.50, -73.57, "America/Toronto"),
        city("Moscow", "RU", 55.76, 37.62, "Europe/Moscow"),
        city("Mumbai", "IN", 19.08, 72.88, "Asia/Kolkata"),
        city("Muscat", "OM", 23.59, 58.41, "Asia/Muscat"),
        city("Nairobi", "KE", -1.29, 36.82, "Africa/Nairobi"),
        city("New York", "US", 40.71, -74.01, "America/New_York"),
        city("Oslo", "NO", 59.91, 10.75, "Europe/Oslo"),
        city("Paris", "FR", 48.86, 2.35, "Europe/Paris"),
        city("Philadelphia", "US", 39.95, -75.17, "America/New_York"),
        city("Phoenix", "US", 33.45, -112.07, "America/Phoenix"),
        city("Riyadh", "SA", 24.71, 46.68, "Asia/Riyadh"),
        city("Rome", "IT", 41.90, 12.50, "Europe/Rome"),
        city("San Francisco", "US", 37.77, -122.42, "America/Los_Angeles"),
        city("Sanaa", "YE", 15.37, 44.19, "Asia/Aden"),
        city("São Paulo", "BR", -23.55, -46.63, "America/Sao_Paulo"),
        city("Seattle", "US", 47.61, -122.33, "America/Los_Angeles"),
        city("Shanghai", "CN", 31.23, 121.47, "Asia/Shanghai"),
        city("Singapore", "SG", 1.35, 103.82, "Asia/Singapore"),
        city("Stockholm", "SE", 59.33, 18.07, "Europe/Stockholm"),
        city("Surabaya", "ID", -7.26, 112.75, "Asia/Jakarta"),
        city("Sydney", "AU", -33.87, 151.21, "Australia/Sydney"),
        city("Tashkent", "UZ", 41.30, 69.24, "Asia/Tashkent"),
        city("Tehran", "IR", 35.69, 51.39, "Asia/Tehran"),
        city("Tel Aviv", "IL", 32.09, 34.78, "Asia/Jerusalem"),
        city("Tokyo", "JP", 35.68, 139.69, "Asia/Tokyo"),
        city("Toronto", "CA", 43.65, -79.38, "America/Toronto"),
        city("Tunis", "TN", 36.81, 10.18, "Africa/Tunis"),
        city("Vancouver", "CA", 49.28, -123.12, "America/Vancouver"),
        city("Vienna", "AT", 48.21, 16.37, "Europe/Vienna"),
        city("Warsaw", "PL", 52.23, 21.01, "Europe/Warsaw"),
        city("Washington", "US", 38.91, -77.04, "America/New_York"),
        city("Zurich", "CH", 47.38, 8.54, "Europe/Zurich"),
    ]
}
