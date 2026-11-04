import Foundation

/// Hijri dates from Foundation's Umm al-Qura calendar. No custom calendar math.
///
/// The civil Umm al-Qura date can differ by a day from local moon sighting.
public enum HijriDate {
    public static func components(of date: Date, in timeZone: TimeZone) -> (year: Int, month: Int, day: Int) {
        var calendar = Calendar(identifier: .islamicUmmAlQura)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return (parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// For example "1 Ramadan 1445 AH".
    public static func formatted(_ date: Date, in timeZone: TimeZone, locale: Locale = Locale(identifier: "en_US_POSIX")) -> String {
        let formatter = DateFormatter()
        var calendar = Calendar(identifier: .islamicUmmAlQura)
        calendar.timeZone = timeZone
        formatter.calendar = calendar
        formatter.timeZone = timeZone
        formatter.locale = locale
        formatter.dateFormat = "d MMMM y G"
        return formatter.string(from: date)
    }
}
