// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Personal/ReminderPreference.swift
import Foundation

public struct ReminderPreference: PrivateRecord, Equatable {
    public static let recordKey = "preferences.reminder"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.personalPreferences]

    public var enabled: Bool
    public let time: ReminderTime

    public init(enabled: Bool, time: ReminderTime) {
        self.enabled = enabled
        self.time = time
    }
}

public struct PrayerReminderPreference: PrivateRecord, Equatable {
    public static let recordKey = "preferences.prayer-reminder"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.personalPreferences]

    public var adhan = false
    public var beforeIqamah = false
    public var iqamahOffsets: [DailyPrayer: Int] = [:]

    public init() {}

    public func iqamahReminder(for prayer: DailyPrayer, adhanAt: Date) -> Date? {
        guard beforeIqamah, let minutes = iqamahOffsets[prayer], (0...120).contains(minutes) else { return nil }
        return adhanAt.addingTimeInterval(TimeInterval((minutes - 10) * 60))
    }
}
