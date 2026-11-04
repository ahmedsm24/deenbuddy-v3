import Foundation
import XCTest
@testable import DeenBuddyKit

final class TogetherModelTests: XCTestCase {
    private func day(_ year: Int, _ month: Int, _ day: Int) throws -> LogicalDay {
        try XCTUnwrap(LogicalDay(year: year, month: month, day: day))
    }

    private func zone(_ identifier: String) throws -> TimeZone {
        try XCTUnwrap(TimeZone(identifier: identifier))
    }

    private func instant(_ iso: String) throws -> Date {
        let formatter = ISO8601DateFormatter()
        return try XCTUnwrap(formatter.date(from: iso))
    }

    // MARK: Logical days

    func testTheSameInstantFallsOnDifferentDaysInDifferentTimeZones() throws {
        let moment = try instant("2026-11-04T23:30:00Z")
        XCTAssertEqual(LogicalDay(date: moment, timeZone: try zone("America/Los_Angeles")), try day(2026, 11, 4))
        XCTAssertEqual(LogicalDay(date: moment, timeZone: try zone("Pacific/Auckland")), try day(2026, 11, 5))
        XCTAssertEqual(LogicalDay(date: moment, timeZone: try zone("Asia/Karachi")), try day(2026, 11, 5))
    }

    func testDayBoundariesAcrossDaylightSavingTransitions() throws {
        let chicago = try zone("America/Chicago")
        // Spring forward on 2026-03-08: that local day has 23 hours.
        XCTAssertEqual(LogicalDay(date: try instant("2026-03-08T07:59:59Z"), timeZone: chicago), try day(2026, 3, 8))
        XCTAssertEqual(LogicalDay(date: try instant("2026-03-09T04:59:59Z"), timeZone: chicago), try day(2026, 3, 8))
        XCTAssertEqual(LogicalDay(date: try instant("2026-03-09T05:00:00Z"), timeZone: chicago), try day(2026, 3, 9))
        // Fall back on 2026-11-01: that local day has 25 hours.
        XCTAssertEqual(LogicalDay(date: try instant("2026-11-01T05:00:00Z"), timeZone: chicago), try day(2026, 11, 1))
        XCTAssertEqual(LogicalDay(date: try instant("2026-11-02T05:59:59Z"), timeZone: chicago), try day(2026, 11, 1))
        XCTAssertEqual(LogicalDay(date: try instant("2026-11-02T06:00:00Z"), timeZone: chicago), try day(2026, 11, 2))
        // Day arithmetic is unaffected by the transitions.
        XCTAssertEqual(try day(2026, 3, 7).adding(days: 2), try day(2026, 3, 9))
        XCTAssertEqual(try day(2026, 10, 31).days(until: day(2026, 11, 2)), 2)
    }

    func testDayArithmeticAndOrdering() throws {
        XCTAssertEqual(try day(2026, 2, 28).adding(days: 1), try day(2026, 3, 1))
        XCTAssertEqual(try day(2028, 2, 28).adding(days: 1), try day(2028, 2, 29))
        XCTAssertEqual(try day(2026, 12, 31).adding(days: 1), try day(2027, 1, 1))
        XCTAssertEqual(try day(2026, 1, 1).adding(days: -1), try day(2025, 12, 31))
        XCTAssertEqual(try day(2026, 11, 4).days(until: day(2027, 11, 4)), 365)
        XCTAssertEqual(try day(2026, 11, 4).days(until: day(2026, 11, 1)), -3)
        XCTAssertLessThan(try day(2026, 11, 4), try day(2026, 11, 5))
        XCTAssertLessThan(try day(2026, 12, 31), try day(2027, 1, 1))
    }

    func testInvalidCalendarDaysAreRejected() {
        XCTAssertNil(LogicalDay(year: 2026, month: 2, day: 29))
        XCTAssertNil(LogicalDay(year: 2026, month: 13, day: 1))
        XCTAssertNil(LogicalDay(year: 2026, month: 4, day: 31))
        XCTAssertNil(LogicalDay(year: 2026, month: 1, day: 0))
        XCTAssertNil(LogicalDay(year: 0, month: 1, day: 1))
        XCTAssertNotNil(LogicalDay(year: 2028, month: 2, day: 29))
    }

    func testLogicalDayIsCodedAsACalendarDayString() throws {
        let encoded = try JSONEncoder().encode([try day(2026, 11, 4)])
        XCTAssertEqual(String(decoding: encoded, as: UTF8.self), "[\"2026-11-04\"]")
        XCTAssertEqual(try JSONDecoder().decode([LogicalDay].self, from: encoded), [try day(2026, 11, 4)])

        for invalid in ["[\"2026-13-01\"]", "[\"2026-2-1\"]", "[\"2026-02-30\"]", "[\"20261104\"]"] {
            XCTAssertThrowsError(try JSONDecoder().decode([LogicalDay].self, from: Data(invalid.utf8)), invalid)
        }
    }

    func testWeeklyScheduleUsesTheLogicalWeekday() throws {
        let wednesday = try day(2026, 11, 4)
        XCTAssertEqual(wednesday.weekday, .wednesday)
        XCTAssertTrue(HabitSchedule.daily.isScheduled(on: wednesday))
        XCTAssertTrue(HabitSchedule.weekly(days: [.monday, .wednesday]).isScheduled(on: wednesday))
        XCTAssertFalse(HabitSchedule.weekly(days: [.monday, .wednesday]).isScheduled(on: wednesday.adding(days: 1)))
    }

    // MARK: Shared records

    func testCompletionEventCarriesOnlyTheAllowListedFields() throws {
        let event = HabitCompletionEvent(
            habitID: UUID(), habitRevision: 1, participant: .random(), logicalDay: try day(2026, 11, 4),
            recordedAt: Fixed.instant, timeZone: try zone("America/Chicago")
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: encoder.encode(event)) as? [String: Any])

        XCTAssertEqual(
            Set(object.keys),
            ["id", "habitID", "habitRevision", "participant", "logicalDay", "recordedAt", "timeZoneIdentifier", "version"]
        )
        XCTAssertEqual(object["logicalDay"] as? String, "2026-11-04")
        XCTAssertEqual(object["timeZoneIdentifier"] as? String, "America/Chicago")
        XCTAssertEqual(object["version"] as? Int, HabitCompletionEvent.currentVersion)
    }

    func testEncouragementIsPredefinedOnly() throws {
        let message = EncouragementMessage(template: .makingDua, sender: .random(), sentAt: Fixed.instant)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: encoder.encode(message)) as? [String: Any])

        XCTAssertEqual(Set(object.keys), ["id", "template", "sender", "sentAt"])
        XCTAssertEqual(object["template"] as? String, "makingDua")
        XCTAssertTrue(EncouragementTemplate.allCases.allSatisfy { !$0.text.isEmpty })
    }

    func testSharedHabitValidation() throws {
        let start = try day(2026, 11, 4)
        let proposer = ParticipantID.random()
        XCTAssertNoThrow(try SharedHabitDefinition(name: "Read Quran", kind: .quranReading, startDay: start, proposedBy: proposer).validate())

        let cases: [(SharedHabitDefinition, SharedHabitDefinition.ValidationError)] = [
            (SharedHabitDefinition(name: "  ", kind: .dhikr, startDay: start, proposedBy: proposer), .emptyName),
            (SharedHabitDefinition(name: String(repeating: "a", count: 61), kind: .dhikr, startDay: start, proposedBy: proposer), .nameTooLong),
            (SharedHabitDefinition(name: "Walk", summary: String(repeating: "a", count: 281), kind: .walking, startDay: start, proposedBy: proposer), .summaryTooLong),
            (SharedHabitDefinition(revision: 0, name: "Walk", kind: .walking, startDay: start, proposedBy: proposer), .invalidRevision),
            (SharedHabitDefinition(name: "Walk", kind: .walking, startDay: start, rules: SharedHabitRules(completionsRequiredPerParticipant: 0), proposedBy: proposer), .invalidCompletionRequirement),
            (SharedHabitDefinition(name: "Walk", kind: .walking, schedule: .weekly(days: []), startDay: start, proposedBy: proposer), .emptyWeeklySchedule),
        ]
        for (habit, expected) in cases {
            XCTAssertThrowsError(try habit.validate()) { error in
                XCTAssertEqual(error as? SharedHabitDefinition.ValidationError, expected)
            }
        }
    }

    func testNewHabitsStartAsProposalsVisibleOnlyAsCompletionStatus() throws {
        let habit = SharedHabitDefinition(name: "Read Quran", kind: .quranReading, startDay: try day(2026, 11, 4), proposedBy: .random())
        XCTAssertEqual(habit.status, .proposed)
        XCTAssertEqual(habit.visibility, .completionStatusOnly)
        XCTAssertEqual(habit.revision, 1)
    }

    func testChallengeEndDayAndValidation() throws {
        let start = try day(2026, 11, 4)
        let habitID = UUID()
        let week = SharedChallenge(title: "Gratitude", goal: "Write one thing daily", habitIDs: [habitID], duration: .sevenDays, startDay: start)
        XCTAssertEqual(week.endDay, try day(2026, 11, 10))
        XCTAssertEqual(SharedChallenge(title: "Quran", goal: "", habitIDs: [habitID], duration: .thirtyDays, startDay: start).endDay, try day(2026, 12, 3))
        XCTAssertNoThrow(try week.validate())

        XCTAssertThrowsError(try SharedChallenge(title: " ", goal: "", habitIDs: [habitID], duration: .sevenDays, startDay: start).validate())
        XCTAssertThrowsError(try SharedChallenge(title: "A", goal: "", habitIDs: [], duration: .sevenDays, startDay: start).validate())
        XCTAssertThrowsError(try SharedChallenge(title: "A", goal: "", habitIDs: [habitID], duration: .custom(days: 1), startDay: start).validate())
        XCTAssertThrowsError(try SharedChallenge(title: "A", goal: "", habitIDs: [habitID], duration: .custom(days: 400), startDay: start).validate())
    }

    func testReminderTimeValidation() {
        XCTAssertNotNil(ReminderTime(hour: 0, minute: 0))
        XCTAssertNotNil(ReminderTime(hour: 23, minute: 59))
        XCTAssertNil(ReminderTime(hour: 24, minute: 0))
        XCTAssertNil(ReminderTime(hour: 7, minute: 60))
    }

    func testLedgerRoundTripsThroughTheSharedStore() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let store = LocalDataStack(rootDirectory: root).sharedStore
        let me = ParticipantID.random()
        let start = try day(2026, 11, 4)
        let habit = SharedHabitDefinition(
            name: "Read Quran", kind: .quranReading, schedule: .weekly(days: [.friday]), startDay: start,
            suggestedReminder: ReminderTime(hour: 21, minute: 0), status: .active, proposedBy: me
        )
        let ledger = TogetherLedger(
            connection: PartnerConnection(localParticipant: me, partnerParticipant: .random(), partnerDisplayName: "Partner", establishedAt: Fixed.instant),
            habits: [habit],
            challenges: [SharedChallenge(title: "Gratitude", goal: "Daily", habitIDs: [habit.id], duration: .custom(days: 10), startDay: start)]
        )

        XCTAssertNil(try store.load(TogetherLedger.self))
        XCTAssertEqual(TogetherLedger().connectionState, .notConnected)
        try store.save(ledger)
        let loaded = try XCTUnwrap(try store.load(TogetherLedger.self))
        XCTAssertEqual(loaded, ledger)
        XCTAssertEqual(loaded.connectionState, .connected(try XCTUnwrap(ledger.connection)))
    }

    // MARK: Dashboard example

    func testExampleSnapshotIsFlaggedAndCoversTheLastSevenDays() throws {
        let today = try day(2026, 11, 4)
        let example = TogetherDashboardSnapshot.example(today: today)

        XCTAssertTrue(example.isExample)
        XCTAssertEqual(example.week.count, 7)
        XCTAssertEqual(example.week.first?.day, try day(2026, 10, 29))
        XCTAssertEqual(example.week.last?.day, today)
        XCTAssertEqual(example.weeklyCompletedDays, 5)
        XCTAssertFalse(example.habits.isEmpty)
        XCTAssertTrue(example.habits.allSatisfy { $0.streak.current <= $0.streak.longest })
    }
}
