import Foundation
import XCTest
@testable import DeenBuddyKit

/// A shared record that wrongly declares a private category.
private struct MislabeledSharedRecord: SharedRecord, Equatable {
    static let recordKey = "test.mislabeled"
    static let schemaVersion = 1
    static let dataCategories = [DataCategoryCatalog.journal]
    let note: String
}

/// A shared record type that reuses the private name record's key, used to
/// simulate a private file being copied into the shared directory.
private struct SharedImpostor: SharedRecord, Equatable {
    static let recordKey = NamePreference.recordKey
    static let schemaVersion = 1
    static let dataCategories = [DataCategoryCatalog.connectionMetadata]
    let choice: String
}

final class DataDomainSeparationTests: XCTestCase {
    private let secretName = "Zainab Secret-Name"

    private func sampleLedger() throws -> TogetherLedger {
        let me = ParticipantID.random()
        let partner = ParticipantID.random()
        let today = try XCTUnwrap(LogicalDay(year: 2026, month: 11, day: 4))
        let habit = SharedHabitDefinition(name: "Read Quran", kind: .quranReading, startDay: today, status: .active, proposedBy: me)
        return TogetherLedger(
            connection: PartnerConnection(localParticipant: me, partnerParticipant: partner, partnerDisplayName: "Partner", establishedAt: Fixed.instant),
            habits: [habit],
            completionEvents: [
                HabitCompletionEvent(
                    habitID: habit.id, habitRevision: 1, participant: me, logicalDay: today,
                    recordedAt: Fixed.instant, timeZone: try XCTUnwrap(TimeZone(identifier: "America/Chicago"))
                ),
            ],
            encouragements: [EncouragementMessage(template: .proudOfYou, sender: partner, sentAt: Fixed.instant)]
        )
    }

    func testPrivateAndSharedRecordsLiveInSeparateDirectories() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)

        try stack.privateStore.save(NamePreference.custom(secretName))
        try stack.sharedStore.save(sampleLedger())

        XCTAssertEqual(stack.privateStore.directory.lastPathComponent, "Private")
        XCTAssertEqual(stack.sharedStore.directory.lastPathComponent, "Shared")
        XCTAssertEqual(stack.privateStore.storedRecordKeys(), [NamePreference.recordKey])
        XCTAssertEqual(stack.sharedStore.storedRecordKeys(), [TogetherLedger.recordKey])
    }

    func testPrivateValuesNeverAppearInSharedFilesOrOutboundBytes() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let ledger = try sampleLedger()

        try stack.privateStore.save(NamePreference.custom(secretName))
        try stack.privateStore.save(BirthdayPresentationRecord(outcome: .finished, completedAt: Fixed.instant))
        try stack.sharedStore.save(ledger)

        let secret = Data(secretName.utf8)
        let privateBytes = try Data(contentsOf: stack.privateStore.fileURL(for: NamePreference.self))
        XCTAssertNotNil(privateBytes.range(of: secret), "control: the private file holds the name")

        let sharedFiles = try FileManager.default.contentsOfDirectory(at: stack.sharedStore.directory, includingPropertiesForKeys: nil)
        XCTAssertFalse(sharedFiles.isEmpty)
        for file in sharedFiles {
            let bytes = try Data(contentsOf: file)
            XCTAssertNil(bytes.range(of: secret), "\(file.lastPathComponent) contains private data")
            XCTAssertNil(bytes.range(of: Data(BirthdayPresentationRecord.recordKey.utf8)))
        }

        let outbound = try SharedOutbound.completion(XCTUnwrap(ledger.completionEvents.first))
        XCTAssertNil(outbound.range(of: secret))
        XCTAssertNil(outbound.range(of: Data("America/Chicago".utf8)))
        let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: outbound) as? [String: Any])
        XCTAssertEqual(Set(payload.keys), ["id", "habitID", "habitRevision", "logicalDay", "version"])

        let encouragement = try SharedOutbound.encouragement(XCTUnwrap(ledger.encouragements.first))
        let encouragementPayload = try XCTUnwrap(JSONSerialization.jsonObject(with: encouragement) as? [String: Any])
        XCTAssertEqual(Set(encouragementPayload.keys), ["id", "template"])
    }

    func testEveryRecordTypeDeclaresOnlyCategoriesOfItsOwnDomain() {
        for entry in RecordRegistry.entries {
            XCTAssertFalse(entry.categories.isEmpty, "\(entry.typeName) declares no categories")
            for category in entry.categories {
                XCTAssertEqual(category.domain, entry.domain, "\(entry.typeName) declares \(category.id)")
            }
        }
        XCTAssertEqual(
            Dictionary(uniqueKeysWithValues: RecordRegistry.entries.map { ($0.typeName, $0.domain) }),
            [
                "NamePreference": .private,
                "BirthdayPresentationRecord": .private,
                "AppTourRecord": .private,
                "ExperiencePreference": .private,
                "ThemePreference": .private,
                "QuranReading": .private,
                "DhikrProgress": .private,
                "PrivateEntries": .private,
                "CompanionConversation": .private,
                "CompanionMemory": .private,
                "QuranListening": .private,
                "PrayerPreference": .private,
                "PrayerHistory": .private,
                "DuaFavorites": .private,
                "ReminderPreference": .private,
                "PrayerReminderPreference": .private,
                "ExcusalLog": .private,
                "TogetherLedger": .shared,
                "TogetherSyncState": .shared,
            ]
        )
    }

    func testSharedRecordDeclaringPrivateCategoryIsRefusedByStore() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let record = MislabeledSharedRecord(note: "private journal text")

        XCTAssertThrowsError(try stack.sharedStore.save(record)) { error in
            XCTAssertEqual(error as? DomainStoreError, .categoryDomainMismatch(recordKey: "test.mislabeled", category: "journal"))
        }
        XCTAssertEqual(stack.sharedStore.storedRecordKeys(), [])
    }

    func testPrivateFileCopiedIntoSharedDirectoryIsRejected() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        try stack.privateStore.save(NamePreference.custom(secretName))

        try FileManager.default.createDirectory(at: stack.sharedStore.directory, withIntermediateDirectories: true)
        try FileManager.default.copyItem(
            at: stack.privateStore.fileURL(for: NamePreference.self),
            to: stack.sharedStore.fileURL(for: SharedImpostor.self)
        )

        XCTAssertThrowsError(try stack.sharedStore.load(SharedImpostor.self)) { error in
            XCTAssertEqual(
                error as? DomainStoreError,
                .domainMismatch(recordKey: NamePreference.recordKey, expected: .shared, found: .private)
            )
        }
    }

    func testDeletingOneDomainLeavesTheOtherIntact() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        try stack.privateStore.save(NamePreference.full)
        try stack.sharedStore.save(sampleLedger())

        try stack.sharedStore.deleteAll()

        XCTAssertEqual(stack.sharedStore.storedRecordKeys(), [])
        XCTAssertEqual(try stack.privateStore.load(NamePreference.self), .full)
    }

    /// Section 8's lists, plus excused days (private) and reason-free paused
    /// days (shared) from approved decision 3.
    func testCatalogMatchesSection8AndTheExcusedDayDecision() {
        XCTAssertEqual(
            DataCategoryCatalog.privateCategories.map(\.id),
            ["journal", "ai-conversations", "prayer-tracking", "excused-days", "private-habits",
             "personal-notes", "reflections", "personal-preferences", "favorites"]
        )
        XCTAssertEqual(
            DataCategoryCatalog.sharedCategories.map(\.id),
            ["shared-habit-definitions", "completion-events", "paused-days", "shared-challenges",
             "shared-streaks", "encouragement", "connection-metadata"]
        )
        XCTAssertTrue(DataCategoryCatalog.privateCategories.allSatisfy { $0.domain == .private })
        XCTAssertTrue(DataCategoryCatalog.sharedCategories.allSatisfy { $0.domain == .shared })
        XCTAssertEqual(Set(DataCategoryCatalog.all.map(\.id)).count, DataCategoryCatalog.all.count)
    }

    func testDomainsUseDistinctDirectoriesAndProtectionClasses() {
        XCTAssertNotEqual(DataDomainKind.private.directoryName, DataDomainKind.shared.directoryName)
        XCTAssertEqual(DataDomainKind.private.fileProtection, .complete)
        XCTAssertEqual(DataDomainKind.shared.fileProtection, .completeUntilFirstUserAuthentication)
    }
}
