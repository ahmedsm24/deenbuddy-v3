import Foundation
import XCTest
@testable import DeenBuddyKit

/// Approved decision 3: private excused-day and pause handling for prayer and
/// shared habits, where no partner may see the reason.
final class ExcusalTests: XCTestCase {
    private let privateReason = "Visiting my grandmother in the hospital"

    private func day(_ year: Int, _ month: Int, _ day: Int) throws -> LogicalDay {
        try XCTUnwrap(LogicalDay(year: year, month: month, day: day))
    }

    func testExcusalsArePrivateAndPauseNoticesAreShared() {
        XCTAssertEqual(ExcusalLog.Domain.kind, .private)
        XCTAssertEqual(ExcusalLog.dataCategories, [DataCategoryCatalog.excusedDays])
        XCTAssertEqual(DataCategoryCatalog.excusedDays.domain, .private)
        XCTAssertEqual(DataCategoryCatalog.pausedDays.domain, .shared)
        XCTAssertTrue(TogetherLedger.dataCategories.contains(DataCategoryCatalog.pausedDays))
    }

    func testPrayerExcusalsNeverProduceAPartnerNotice() throws {
        let excusal = Excusal(scope: .prayerTracking, firstDay: try day(2026, 11, 4), lastDay: try day(2026, 11, 10), privateNote: privateReason)
        XCTAssertNil(excusal.pauseNotice(from: .random()))
    }

    func testPauseNoticeCarriesOnlyTheAllowListedFields() throws {
        let habitID = UUID()
        let me = ParticipantID.random()
        let excusal = Excusal(
            scope: .sharedHabit(id: habitID), firstDay: try day(2026, 11, 4), lastDay: try day(2026, 11, 6),
            privateNote: privateReason
        )
        let notice = try XCTUnwrap(excusal.pauseNotice(from: me))
        XCTAssertEqual(notice.habitID, habitID)
        XCTAssertEqual(notice.participant, me)
        XCTAssertTrue(notice.covers(try day(2026, 11, 5)))
        XCTAssertFalse(notice.covers(try day(2026, 11, 7)))

        let bytes = try JSONEncoder().encode(notice)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        XCTAssertEqual(Set(object.keys), ["id", "habitID", "participant", "firstDay", "lastDay", "version"])
        XCTAssertEqual(object["firstDay"] as? String, "2026-11-04")
        XCTAssertNil(bytes.range(of: Data(privateReason.utf8)))
    }

    func testPrivateReasonNeverAppearsInSharedFilesOrOutboundBytes() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let me = ParticipantID.random()
        let habit = SharedHabitDefinition(name: "Read Quran", kind: .quranReading, startDay: try day(2026, 11, 1), status: .active, proposedBy: me)
        let pause = Excusal(scope: .sharedHabit(id: habit.id), firstDay: try day(2026, 11, 4), lastDay: try day(2026, 11, 6), privateNote: privateReason)
        let prayer = Excusal(scope: .prayerTracking, firstDay: try day(2026, 11, 4), lastDay: try day(2026, 11, 10), privateNote: privateReason)
        let log = ExcusalLog(excusals: [pause, prayer])
        let ledger = TogetherLedger(habits: [habit], pauseNotices: log.excusals.compactMap { $0.pauseNotice(from: me) })

        try stack.privateStore.save(log)
        try stack.sharedStore.save(ledger)

        let reason = Data(privateReason.utf8)
        let privateBytes = try Data(contentsOf: stack.privateStore.fileURL(for: ExcusalLog.self))
        XCTAssertNotNil(privateBytes.range(of: reason), "control: the private file holds the reason")
        XCTAssertEqual(ledger.pauseNotices.count, 1, "only the shared-habit pause produces a notice")

        let sharedBytes = try Data(contentsOf: stack.sharedStore.fileURL(for: TogetherLedger.self))
        XCTAssertNil(sharedBytes.range(of: reason))
        XCTAssertNil(sharedBytes.range(of: Data("prayerTracking".utf8)))
        let outbound = try SharedOutbound.pause(XCTUnwrap(ledger.pauseNotices.first))
        let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: outbound) as? [String: Any])
        XCTAssertEqual(Set(payload.keys), ["id", "habitID", "firstDay", "lastDay", "version"])
        XCTAssertNil(outbound.range(of: reason))
        XCTAssertEqual(try stack.privateStore.load(ExcusalLog.self), log)
    }

    func testExcusedDaysAreInclusiveAndScoped() throws {
        let habitID = UUID()
        let log = ExcusalLog(excusals: [
            Excusal(scope: .prayerTracking, firstDay: try day(2026, 11, 4), lastDay: try day(2026, 11, 6)),
        ])
        XCTAssertTrue(log.isExcused(try day(2026, 11, 4), for: .prayerTracking))
        XCTAssertTrue(log.isExcused(try day(2026, 11, 6), for: .prayerTracking))
        XCTAssertFalse(log.isExcused(try day(2026, 11, 7), for: .prayerTracking))
        XCTAssertFalse(log.isExcused(try day(2026, 11, 5), for: .sharedHabit(id: habitID)), "excusing prayer pauses no shared habit")
    }

    func testExcusalValidation() throws {
        let start = try day(2026, 11, 4)
        XCTAssertNoThrow(try Excusal(scope: .prayerTracking, firstDay: start, lastDay: start).validate())
        XCTAssertNoThrow(try Excusal(scope: .prayerTracking, firstDay: start, lastDay: start.adding(days: 365)).validate())

        let cases: [(Excusal, Excusal.ValidationError)] = [
            (Excusal(scope: .prayerTracking, firstDay: start, lastDay: start.adding(days: -1)), .lastDayBeforeFirstDay),
            (Excusal(scope: .prayerTracking, firstDay: start, lastDay: start.adding(days: 366)), .tooManyDays),
            (Excusal(scope: .prayerTracking, firstDay: start, lastDay: start, privateNote: String(repeating: "a", count: 281)), .noteTooLong),
        ]
        for (excusal, expected) in cases {
            XCTAssertThrowsError(try excusal.validate()) { error in
                XCTAssertEqual(error as? Excusal.ValidationError, expected)
            }
        }
    }

    func testLedgerWithPauseNoticesRoundTripsThroughTheSharedStore() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let store = LocalDataStack(rootDirectory: root).sharedStore
        let notice = HabitPauseNotice(habitID: UUID(), participant: .random(), firstDay: try day(2026, 11, 4), lastDay: try day(2026, 11, 5))
        let ledger = TogetherLedger(pauseNotices: [notice])

        try store.save(ledger)

        XCTAssertEqual(try store.load(TogetherLedger.self)?.pauseNotices, [notice])
    }
}
