// Packages/DeenBuddyKit/Tests/DeenBuddyKitTests/PrayerPracticeTests.swift
import Foundation
import XCTest
@testable import DeenBuddyKit

final class PrayerPracticeTests: XCTestCase {
    func testOptionalPrayersStaySeparateFromDailyCountAndRoundTrip() throws {
        let date = LogicalDay(date: Date(timeIntervalSince1970: 1_700_000_000), timeZone: .gmt)
        var history = PrayerHistory()
        history.toggle(.fajr, on: date)
        history.toggleOptional(.tahajjud, on: date)
        XCTAssertTrue(history.completedOptional(.tahajjud, on: date))
        XCTAssertEqual(history.completions(for: date), [.fajr])
        let restored = try JSONDecoder().decode(PrayerHistory.self, from: JSONEncoder().encode(history))
        XCTAssertEqual(restored, history)
    }

    func testIqamahAlertsRequireOptInAndAValidOffset() {
        let adhan = Date(timeIntervalSince1970: 1_700_000_000)
        var alerts = PrayerReminderPreference()
        XCTAssertFalse(alerts.adhan)
        XCTAssertFalse(alerts.beforeIqamah)
        alerts.iqamahOffsets[.fajr] = 25
        XCTAssertNil(alerts.iqamahReminder(for: .fajr, adhanAt: adhan))
        alerts.beforeIqamah = true
        XCTAssertEqual(alerts.iqamahReminder(for: .fajr, adhanAt: adhan), adhan.addingTimeInterval(15 * 60))
        XCTAssertNil(alerts.iqamahReminder(for: .dhuhr, adhanAt: adhan))
        alerts.iqamahOffsets[.dhuhr] = -1
        XCTAssertNil(alerts.iqamahReminder(for: .dhuhr, adhanAt: adhan))
        alerts.iqamahOffsets[.dhuhr] = 5
        XCTAssertEqual(alerts.iqamahReminder(for: .dhuhr, adhanAt: adhan), adhan.addingTimeInterval(-5 * 60))
    }

    func testRaleighPrayerTimesMatchPublishedAdhanFixture() throws {
        let day = try XCTUnwrap(LogicalDay(year: 2015, month: 7, day: 12))
        var preferences = PrayerPreference()
        preferences.location = try XCTUnwrap(GeoPoint(latitude: 35.7750, longitude: -78.6336))
        preferences.timeZoneID = "America/New_York"
        preferences.asr = .hanafi
        let schedule = try XCTUnwrap(PrayerCalculation.times(for: day, preferences: preferences))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = preferences.timeZone(fallback: .gmt)
        let actual = try DailyPrayer.allCases.map { prayer -> String in
            let date = try XCTUnwrap(schedule[prayer])
            let c = calendar.dateComponents([.hour, .minute], from: date)
            return String(format: "%02d:%02d", c.hour ?? -1, c.minute ?? -1)
        }
        XCTAssertEqual(actual, ["04:42", "13:21", "18:22", "20:32", "21:57"])

        preferences.asr = .earlier
        let earlier = try XCTUnwrap(PrayerCalculation.times(for: day, preferences: preferences)?[.asr])
        XCTAssertLessThan(earlier, try XCTUnwrap(schedule[.asr]))
    }

    func testKnownQiblaDirectionsAndCompassWraparound() throws {
        let fixtures = [(38.9072, -77.0369, 56.560), (51.5074, -0.1278, 118.987), (-33.8688, 151.2093, 277.499)]
        for (latitude, longitude, expected) in fixtures {
            let point = try XCTUnwrap(GeoPoint(latitude: latitude, longitude: longitude))
            XCTAssertEqual(try XCTUnwrap(PrayerCalculation.qiblaBearing(from: point)), expected, accuracy: 0.001)
        }
        XCTAssertEqual(PrayerCalculation.relativeBearing(3, trueHeading: 358), 5)
        XCTAssertEqual(PrayerCalculation.relativeBearing(358, trueHeading: 3), -5)
        XCTAssertNil(GeoPoint(latitude: .nan, longitude: 0))
    }

    func testPrivateProgressSkipsExcusalWithoutDeletingCheckIns() throws {
        let day = try XCTUnwrap(LogicalDay(year: 2026, month: 11, day: 7))
        var history = PrayerHistory()
        history.toggle(.fajr, on: day)
        history.toggle(.isha, on: day.adding(days: -1))
        let excusals = ExcusalLog(excusals: [Excusal(scope: .prayerTracking, firstDay: day, lastDay: day)])
        XCTAssertEqual(history.count(last: 7, through: day, excusals: excusals), 1)
        XCTAssertEqual(history.completions(for: day), [.fajr])
        XCTAssertNil(excusals.excusals.first?.pauseNotice(from: .random()))
    }

    func testPolarDatesWithNoSolarScheduleStayUnavailable() throws {
        let day = try XCTUnwrap(LogicalDay(year: 2026, month: 6, day: 21))
        var preferences = PrayerPreference()
        preferences.location = GeoPoint(latitude: 78.2232, longitude: 15.6469)
        XCTAssertNil(PrayerCalculation.times(for: day, preferences: preferences))
    }
}
