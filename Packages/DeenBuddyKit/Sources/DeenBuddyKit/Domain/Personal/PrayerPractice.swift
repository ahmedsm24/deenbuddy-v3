// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Personal/PrayerPractice.swift
import Adhan
import Foundation

public struct GeoPoint: Codable, Equatable, Sendable {
    public let latitude: Double
    public let longitude: Double

    public init?(latitude: Double, longitude: Double) {
        guard (-90...90).contains(latitude), (-180...180).contains(longitude) else { return nil }
        self.latitude = latitude
        self.longitude = longitude
    }

    fileprivate var adhanCoordinates: Coordinates? {
        guard (-90...90).contains(latitude), (-180...180).contains(longitude) else { return nil }
        return Coordinates(latitude: latitude, longitude: longitude)
    }
}

public enum DailyPrayer: String, CaseIterable, Codable, Identifiable, Sendable {
    case fajr, dhuhr, asr, maghrib, isha
    public var id: String { rawValue }
    public var title: String { rawValue.capitalized }
}

public enum PrayerMethod: String, Codable, CaseIterable, Identifiable, Sendable {
    case northAmerica, muslimWorldLeague, egyptian, karachi, ummAlQura, qatar, moonsightingCommittee
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .northAmerica: "North America"
        case .muslimWorldLeague: "Muslim World League"
        case .egyptian: "Egyptian General Authority"
        case .karachi: "University of Islamic Sciences, Karachi"
        case .ummAlQura: "Umm al-Qura"
        case .qatar: "Qatar"
        case .moonsightingCommittee: "Moonsighting Committee"
        }
    }
}

public enum AsrConvention: String, Codable, CaseIterable, Identifiable, Sendable {
    case earlier, hanafi
    public var id: String { rawValue }
    public var title: String { self == .hanafi ? "Hanafi" : "Earlier Asr" }
}

public struct PrayerPreference: PrivateRecord, Equatable {
    public static let recordKey = "preferences.prayer"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.personalPreferences]

    public var location: GeoPoint?
    public var timeZoneID: String?
    public var method: PrayerMethod = .northAmerica
    public var asr: AsrConvention = .earlier

    public init() {}

    public func timeZone(fallback: TimeZone) -> TimeZone {
        timeZoneID.flatMap(TimeZone.init(identifier:)) ?? fallback
    }
}

public enum PrayerCalculation {
    public static func times(for day: LogicalDay, preferences: PrayerPreference) -> [DailyPrayer: Date]? {
        guard let coordinates = preferences.location?.adhanCoordinates,
              let method = CalculationMethod(rawValue: preferences.method.rawValue) else { return nil }

        var parameters = method.params
        parameters.madhab = preferences.asr == .hanafi ? .hanafi : .shafi
        if preferences.method == .ummAlQura {
            var utc = Calendar(identifier: .gregorian)
            utc.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
            if let noon = utc.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)),
               HijriDate.components(of: noon, in: utc.timeZone).month == 9 {
                parameters.ishaInterval = 120
            }
        }

        guard let times = PrayerTimes(
            coordinates: coordinates,
            date: DateComponents(year: day.year, month: day.month, day: day.day),
            calculationParameters: parameters
        ) else { return nil }

        return [.fajr: times.fajr, .dhuhr: times.dhuhr, .asr: times.asr, .maghrib: times.maghrib, .isha: times.isha]
    }

    public static func qiblaBearing(from point: GeoPoint) -> Double? {
        guard let coordinates = point.adhanCoordinates else { return nil }
        // A compass direction is unstable within roughly a city block of the Kaaba.
        guard abs(point.latitude - 21.4225241) > 0.0005 || abs(point.longitude - 39.8261818) > 0.0005 else { return nil }
        return Qibla(coordinates: coordinates).direction
    }

    public static func relativeBearing(_ bearing: Double, trueHeading: Double) -> Double {
        let angle = (bearing - trueHeading).truncatingRemainder(dividingBy: 360)
        if angle > 180 { return angle - 360 }
        if angle < -180 { return angle + 360 }
        return angle
    }
}

public struct PrayerDay: Codable, Equatable, Sendable, Identifiable {
    public let id: LogicalDay
    public var completed: Set<DailyPrayer> = []
}

public enum VoluntaryPrayer: String, CaseIterable, Codable, Identifiable, Sendable {
    case tahajjud = "Tahajjud"
    case istikhara = "Istikhara"
    public var id: Self { self }
}

public struct PrayerHistory: PrivateRecord, Equatable {
    public static let recordKey = "tracking.prayers"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.prayerTracking]
    public private(set) var days: [PrayerDay] = []
    private var optionalDays: [LogicalDay: Set<VoluntaryPrayer>]?

    public func completedOptional(_ prayer: VoluntaryPrayer, on day: LogicalDay) -> Bool {
        optionalDays?[day]?.contains(prayer) ?? false
    }

    public mutating func toggleOptional(_ prayer: VoluntaryPrayer, on day: LogicalDay) {
        var dates = optionalDays ?? [:]
        var prayers = dates[day] ?? []
        if !prayers.insert(prayer).inserted { prayers.remove(prayer) }
        dates[day] = prayers.isEmpty ? nil : prayers
        optionalDays = dates.isEmpty ? nil : dates
    }

    public init() {}

    public func completions(for day: LogicalDay) -> Set<DailyPrayer> {
        days.first { $0.id == day }?.completed ?? []
    }

    public mutating func toggle(_ prayer: DailyPrayer, on day: LogicalDay) {
        var completed = completions(for: day)
        if !completed.insert(prayer).inserted { completed.remove(prayer) }
        if let index = days.firstIndex(where: { $0.id == day }) {
            if completed.isEmpty { days.remove(at: index) } else { days[index].completed = completed }
        } else {
            days.append(PrayerDay(id: day, completed: completed))
        }
    }

    public func count(last numberOfDays: Int, through day: LogicalDay, excusals: ExcusalLog) -> Int {
        guard numberOfDays > 0 else { return 0 }
        let start = day.adding(days: 1 - numberOfDays)
        return days.lazy.filter { $0.id >= start && $0.id <= day && !excusals.isExcused($0.id, for: .prayerTracking) }
            .reduce(0) { $0 + $1.completed.count }
    }
}
