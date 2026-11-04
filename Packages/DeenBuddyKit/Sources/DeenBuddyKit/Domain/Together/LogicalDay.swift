import Foundation

/// A calendar day (year, month, day) that both participants agree on,
/// independent of either device's time zone. Encoded as `YYYY-MM-DD`.
///
/// Shared streaks are keyed by logical day so that the same event history gives
/// the same result on both devices (section 7.5).
public struct LogicalDay: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init?(year: Int, month: Int, day: Int) {
        guard
            (1...9999).contains(year),
            let date = Self.referenceCalendar.date(from: DateComponents(year: year, month: month, day: day))
        else {
            return nil
        }
        let check = Self.referenceCalendar.dateComponents([.year, .month, .day], from: date)
        guard check.year == year, check.month == month, check.day == day else {
            return nil
        }
        self.year = year
        self.month = month
        self.day = day
    }

    /// The day on which `date` falls in `timeZone`.
    public init(date: Date, timeZone: TimeZone) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(unchecked: components)
    }

    private init(unchecked components: DateComponents) {
        year = components.year ?? 1970
        month = components.month ?? 1
        day = components.day ?? 1
    }

    public func adding(days: Int) -> LogicalDay {
        let shifted = Self.referenceCalendar.date(byAdding: .day, value: days, to: referenceDate) ?? referenceDate
        return LogicalDay(unchecked: Self.referenceCalendar.dateComponents([.year, .month, .day], from: shifted))
    }

    /// Whole days from `self` to `other`; negative when `other` is earlier.
    public func days(until other: LogicalDay) -> Int {
        Self.referenceCalendar.dateComponents([.day], from: referenceDate, to: other.referenceDate).day ?? 0
    }

    public var weekday: Weekday {
        let value = Self.referenceCalendar.component(.weekday, from: referenceDate)
        return Weekday(rawValue: value) ?? .sunday
    }

    public var description: String {
        let paddedYear = String(year).leftPadded(to: 4)
        return "\(paddedYear)-\(String(month).leftPadded(to: 2))-\(String(day).leftPadded(to: 2))"
    }

    public static func < (lhs: LogicalDay, rhs: LogicalDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    /// Day arithmetic runs in UTC, which has no daylight-saving transitions.
    private static var referenceCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return calendar
    }

    private var referenceDate: Date {
        Self.referenceCalendar.date(from: DateComponents(year: year, month: month, day: day)) ?? Date(timeIntervalSince1970: 0)
    }
}

extension LogicalDay: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard
            parts.count == 3,
            parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
            let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]),
            let value = LogicalDay(year: year, month: month, day: day)
        else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Expected a YYYY-MM-DD calendar day, found \(text)")
        }
        self = value
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}

public enum Weekday: Int, Codable, CaseIterable, Sendable, Comparable {
    case sunday = 1, monday, tuesday, wednesday, thursday, friday, saturday

    public static func < (lhs: Weekday, rhs: Weekday) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

private extension String {
    func leftPadded(to length: Int) -> String {
        count >= length ? self : String(repeating: "0", count: length - count) + self
    }
}
