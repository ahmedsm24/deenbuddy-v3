import Foundation

/// Original encouragement lines for the Home dashboard.
///
/// These are not religious texts and carry no citations. Verified Quran, dua,
/// and hadith content arrives with Checkpoint 2.
public enum DailyEncouragement {
    public static let lines: [String] = [
        "Today is a fresh page. Begin gently, wherever you are.",
        "Small, steady steps still count. Take one today.",
        "Your heart is allowed to rest. Breathe, and begin again.",
        "Be as kind to yourself as you are to the people you love.",
        "A quiet moment of remembrance can soften a whole day.",
        "Growth is rarely loud. It looks like showing up again.",
        "You don't have to be perfect to be growing.",
    ]

    /// The same line all day, changing at local midnight.
    public static func line(for day: LogicalDay) -> String {
        let epoch = LogicalDay(year: 2000, month: 1, day: 1) ?? day
        let index = epoch.days(until: day) % lines.count
        return lines[(index + lines.count) % lines.count]
    }
}
