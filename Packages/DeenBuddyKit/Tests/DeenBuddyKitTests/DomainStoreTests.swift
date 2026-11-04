import Foundation
import XCTest
@testable import DeenBuddyKit

private struct BadKeyRecord: PrivateRecord {
    static let recordKey = "../escape"
    static let schemaVersion = 1
    static let dataCategories = [DataCategoryCatalog.personalNotes]
}

final class DomainStoreTests: XCTestCase {
    private var root: URL!
    private var store: DomainStore<PrivateDomain>!

    override func setUpWithError() throws {
        root = try makeTemporaryRoot()
        store = LocalDataStack(rootDirectory: root).privateStore
    }

    override func tearDownWithError() throws {
        removeTemporaryRoot(root)
    }

    func testMissingRecordLoadsAsNil() throws {
        XCTAssertNil(try store.load(NamePreference.self))
    }

    func testRoundTrip() throws {
        let preference = try NamePreference.custom("Hamna T.")
        try store.save(preference)
        XCTAssertEqual(try store.load(NamePreference.self), preference)
    }

    func testEnvelopeHeaderIsWritten() throws {
        try store.save(NamePreference.full, savedAt: Fixed.instant)
        let object = try jsonObject(at: store.fileURL(for: NamePreference.self))
        XCTAssertEqual(object["format"] as? String, "deenbuddy.record")
        XCTAssertEqual(object["domain"] as? String, "private")
        XCTAssertEqual(object["recordKey"] as? String, NamePreference.recordKey)
        XCTAssertEqual(object["schemaVersion"] as? Int, 1)
        XCTAssertEqual(object["savedAt"] as? String, "2026-11-04T18:00:00Z")
        let payload = try XCTUnwrap(object["payload"] as? [String: Any])
        XCTAssertEqual(payload["choice"] as? String, "fullName")
    }

    func testCorruptedFileIsReportedAndLeftUntouched() throws {
        try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
        let url = store.fileURL(for: NamePreference.self)
        let garbage = Data("{ not json".utf8)
        try garbage.write(to: url)

        XCTAssertThrowsError(try store.load(NamePreference.self)) { error in
            XCTAssertEqual(error as? DomainStoreError, .corrupted(recordKey: NamePreference.recordKey))
        }
        XCTAssertEqual(try Data(contentsOf: url), garbage)
    }

    func testNewerSchemaVersionIsRejected() throws {
        try store.save(NamePreference.full)
        let url = store.fileURL(for: NamePreference.self)
        var object = try jsonObject(at: url)
        object["schemaVersion"] = 99
        try JSONSerialization.data(withJSONObject: object).write(to: url)

        XCTAssertThrowsError(try store.load(NamePreference.self)) { error in
            XCTAssertEqual(
                error as? DomainStoreError,
                .unsupportedSchemaVersion(recordKey: NamePreference.recordKey, found: 99, supported: 1)
            )
        }
    }

    func testFileRenamedToAnotherRecordKeyIsRejected() throws {
        try store.save(NamePreference.full)
        try FileManager.default.copyItem(
            at: store.fileURL(for: NamePreference.self),
            to: store.fileURL(for: BirthdayPresentationRecord.self)
        )

        XCTAssertThrowsError(try store.load(BirthdayPresentationRecord.self)) { error in
            XCTAssertEqual(
                error as? DomainStoreError,
                .recordKeyMismatch(expected: BirthdayPresentationRecord.recordKey, found: NamePreference.recordKey)
            )
        }
    }

    func testUnreadableFileIsReportedRatherThanTreatedAsMissing() throws {
        // A directory at the record's path makes the read fail, standing in for a
        // file that iOS Data Protection keeps locked.
        try FileManager.default.createDirectory(at: store.fileURL(for: NamePreference.self), withIntermediateDirectories: true)

        XCTAssertThrowsError(try store.load(NamePreference.self)) { error in
            guard case .unreadable(let key, _) = error as? DomainStoreError else {
                return XCTFail("Expected unreadable, got \(error)")
            }
            XCTAssertEqual(key, NamePreference.recordKey)
        }
    }

    func testRecordKeyValidation() {
        XCTAssertTrue(RecordKeyValidator.isValid("personalization.display-name"))
        XCTAssertTrue(RecordKeyValidator.isValid("together.ledger"))
        for invalid in ["", "../escape", "a/b", "Upper", ".hidden", "trailing.", "space key", String(repeating: "a", count: 65)] {
            XCTAssertFalse(RecordKeyValidator.isValid(invalid), invalid)
        }
    }

    func testStoreRefusesInvalidRecordKey() {
        XCTAssertThrowsError(try store.save(BadKeyRecord())) { error in
            XCTAssertEqual(error as? DomainStoreError, .invalidRecordKey("../escape"))
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: root.appendingPathComponent("escape.json").path))
    }

    func testDeleteRemovesOnlyThatRecord() throws {
        try store.save(NamePreference.full)
        try store.save(BirthdayPresentationRecord(outcome: .skipped, completedAt: Fixed.instant))

        try store.delete(BirthdayPresentationRecord.self)

        XCTAssertEqual(store.storedRecordKeys(), [NamePreference.recordKey])
        XCTAssertNoThrow(try store.delete(BirthdayPresentationRecord.self), "deleting a missing record is a no-op")
    }

    func testSaveReportsWriteFailure() throws {
        // A regular file where the domain directory should be makes the write fail.
        try Data().write(to: store.directory)

        XCTAssertThrowsError(try store.save(NamePreference.full)) { error in
            guard case .writeFailed(let key, _) = error as? DomainStoreError else {
                return XCTFail("Expected writeFailed, got \(error)")
            }
            XCTAssertEqual(key, NamePreference.recordKey)
        }
    }

    func testFailuresAreClassifiedAsReadOrWrite() {
        let key = NamePreference.recordKey
        let readFailures: [DomainStoreError] = [
            .unreadable(recordKey: key, reason: ""),
            .corrupted(recordKey: key),
            .domainMismatch(recordKey: key, expected: .private, found: .shared),
            .recordKeyMismatch(expected: key, found: "other"),
            .unsupportedSchemaVersion(recordKey: key, found: 2, supported: 1),
        ]
        let otherFailures: [DomainStoreError] = [
            .invalidRecordKey(key),
            .categoryDomainMismatch(recordKey: key, category: "journal"),
            .writeFailed(recordKey: key, reason: ""),
            .deleteFailed(recordKey: key, reason: ""),
        ]
        XCTAssertTrue(readFailures.allSatisfy(\.isReadFailure))
        XCTAssertFalse(otherFailures.contains(where: \.isReadFailure))
    }
}
