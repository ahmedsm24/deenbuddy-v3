import Foundation
import XCTest
@testable import DeenBuddyKit

final class ContentAndNavigationTests: XCTestCase {
    func testDailyEncouragementIsStableForADayAndRotatesThroughAllLines() throws {
        let start = try XCTUnwrap(LogicalDay(year: 2026, month: 11, day: 4))
        XCTAssertEqual(DailyEncouragement.line(for: start), DailyEncouragement.line(for: start))
        XCTAssertNotEqual(DailyEncouragement.line(for: start), DailyEncouragement.line(for: start.adding(days: 1)))

        let week = (0..<DailyEncouragement.lines.count).map { DailyEncouragement.line(for: start.adding(days: $0)) }
        XCTAssertEqual(Set(week), Set(DailyEncouragement.lines))

        let beforeEpoch = try XCTUnwrap(LogicalDay(year: 1999, month: 12, day: 25))
        XCTAssertTrue(DailyEncouragement.lines.contains(DailyEncouragement.line(for: beforeEpoch)))
    }

    /// Section 6.3: no invented religious citations. These lines are original
    /// encouragement and must not look like quotations of scripture.
    func testEncouragementCarriesNoReligiousCitations() {
        let citationMarkers = ["quran", "qur'an", "surah", "ayah", "hadith", "bukhari", "sahih", "narrated", "prophet", "allah said"]
        let verseReference = try? NSRegularExpression(pattern: "\\d+\\s*:\\s*\\d+")
        let texts = DailyEncouragement.lines + EncouragementTemplate.allCases.map(\.text)
        for text in texts {
            let lowered = text.lowercased()
            for marker in citationMarkers {
                XCTAssertFalse(lowered.contains(marker), "\"\(text)\" contains \(marker)")
            }
            let range = NSRange(text.startIndex..., in: text)
            XCTAssertNil(verseReference?.firstMatch(in: text, range: range), "\"\(text)\" looks like a verse reference")
        }
    }

    func testHijriDateForKnownUmmAlQuraDates() throws {
        let riyadh = try XCTUnwrap(TimeZone(identifier: "Asia/Riyadh"))
        let formatter = ISO8601DateFormatter()

        let ramadanStart = try XCTUnwrap(formatter.date(from: "2024-03-11T09:00:00Z"))
        let components = HijriDate.components(of: ramadanStart, in: riyadh)
        XCTAssertEqual(components.year, 1445)
        XCTAssertEqual(components.month, 9)
        XCTAssertEqual(components.day, 1)

        let eid = try XCTUnwrap(formatter.date(from: "2024-04-10T09:00:00Z"))
        let eidComponents = HijriDate.components(of: eid, in: riyadh)
        XCTAssertEqual(eidComponents.month, 10)
        XCTAssertEqual(eidComponents.day, 1)

        let text = HijriDate.formatted(ramadanStart, in: riyadh)
        XCTAssertTrue(text.hasPrefix("1 Ramadan 1445"), text)
    }

    func testTabsAndFeatureRouting() {
        XCTAssertEqual(AppTab.allCases, [.home, .quran, .aiCompanion, .together, .more])
        XCTAssertNil(Feature.prayer.tab)
        XCTAssertNil(Feature.duas.tab)
        for feature in Feature.allCases {
            if let tab = feature.tab {
                XCTAssertEqual(tab.rawValue, feature.rawValue)
            }
        }
        XCTAssertEqual(Set(AppTab.allCases.map(\.title)).count, AppTab.allCases.count)
        XCTAssertEqual(Set(Feature.allCases.map(\.title)).count, Feature.allCases.count)
    }

    func testAvailableFeaturesAndUpcomingPrivacyExplanations() {
        for feature in Feature.allCases {
            switch feature.status {
            case .available:
                XCTAssertTrue([Feature.together, .quran, .dhikr, .journal, .moments, .prayer, .qibla, .duas, .silversCorner, .aiCompanion, .forYou].contains(feature))
                XCTAssertTrue(feature.isAvailable)
                XCTAssertNil(feature.upcomingSummary)
            case let .upcoming(summary, privacyNote):
                XCTAssertFalse(summary.isEmpty, feature.rawValue)
                XCTAssertFalse(privacyNote.isEmpty, feature.rawValue)
                XCTAssertFalse(feature.isAvailable)
                XCTAssertEqual(feature.upcomingSummary, summary)
                XCTAssertEqual(feature.privacyNote, privacyNote)
            }
        }
        XCTAssertTrue(Feature.journal.isAvailable)
        XCTAssertTrue(Feature.moments.isAvailable)
    }
}
