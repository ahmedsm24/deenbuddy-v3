import Foundation
import XCTest
@testable import DeenBuddyKit

final class BirthdayPresentationTests: XCTestCase {
    func testAttributionIsExactlyAsSpecified() {
        XCTAssertEqual(GiftAttribution.lines, ["Built for Hamna Tameez", "by Ahmed Abdul Naoman"])
    }

    @MainActor
    func testLegacyCompletionShowsRevisedDedicationOnceWithoutResettingPreferences() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let store = stack.privateStore
        try BirthdayPresentationService(store: store).markCompleted(.finished, at: Fixed.instant)
        let url = store.fileURL(for: BirthdayPresentationRecord.self)
        var envelope = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        var payload = try XCTUnwrap(envelope["payload"] as? [String: Any])
        payload.removeValue(forKey: "dedicationRevision")
        envelope["payload"] = payload
        try JSONSerialization.data(withJSONObject: envelope).write(to: url)
        try store.save(NamePreference.full)

        let upgraded = AppModel(dataStack: stack)
        XCTAssertTrue(upgraded.isBirthdayPresentationPending)
        XCTAssertTrue(upgraded.isDedicationUpdate)
        upgraded.completeBirthdayPresentation(.finished)
        XCTAssertEqual(upgraded.namePreference, .full)
        XCTAssertFalse(AppModel(dataStack: stack).isBirthdayPresentationPending)
    }

    func testPresentsOnFreshInstall() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        XCTAssertTrue(BirthdayPresentationService(store: LocalDataStack(rootDirectory: root).privateStore).shouldPresent())
    }

    func testFinishingIsPersistedAndNotShownAgain() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let firstLaunch = BirthdayPresentationService(store: LocalDataStack(rootDirectory: root).privateStore)
        try firstLaunch.markCompleted(.finished, at: Fixed.instant)

        let secondLaunch = BirthdayPresentationService(store: LocalDataStack(rootDirectory: root).privateStore)
        XCTAssertFalse(secondLaunch.shouldPresent())
        XCTAssertEqual(
            try LocalDataStack(rootDirectory: root).privateStore.load(BirthdayPresentationRecord.self),
            BirthdayPresentationRecord(outcome: .finished, completedAt: Fixed.instant)
        )
    }

    func testSkippingAlsoCountsAsShown() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        try BirthdayPresentationService(store: LocalDataStack(rootDirectory: root).privateStore).markCompleted(.skipped, at: Fixed.instant)
        XCTAssertFalse(BirthdayPresentationService(store: LocalDataStack(rootDirectory: root).privateStore).shouldPresent())
    }

    func testCorruptedRecordDoesNotRepeatThePresentation() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let store = LocalDataStack(rootDirectory: root).privateStore
        try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
        try Data("garbage".utf8).write(to: store.fileURL(for: BirthdayPresentationRecord.self))

        XCTAssertFalse(BirthdayPresentationService(store: store).shouldPresent())
    }

    func testUnreadableRecordDoesNotRepeatThePresentation() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let store = LocalDataStack(rootDirectory: root).privateStore
        try FileManager.default.createDirectory(at: store.fileURL(for: BirthdayPresentationRecord.self), withIntermediateDirectories: true)

        XCTAssertFalse(BirthdayPresentationService(store: store).shouldPresent())
    }
}

@MainActor
final class AppModelTests: XCTestCase {
    func testFirstLaunchPresentsWithTheSuggestedName() async throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let model = AppModel(dataStack: LocalDataStack(rootDirectory: root), now: { Fixed.instant })

        XCTAssertTrue(model.isBirthdayPresentationPending)
        XCTAssertEqual(model.greeting, "Assalamu Alaikum, Hamna 🌷")
        XCTAssertEqual(model.selectedTab, .home)
        XCTAssertNil(model.lastStorageError)
    }

    func testFinishingWithANameChoicePersistsBothAcrossRelaunch() async throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let first = AppModel(dataStack: LocalDataStack(rootDirectory: root), now: { Fixed.instant })
        first.completeBirthdayPresentation(.finished, choosing: .full)
        XCTAssertFalse(first.isBirthdayPresentationPending)
        XCTAssertEqual(first.displayName, "Hamna Tameez")

        let relaunched = AppModel(dataStack: LocalDataStack(rootDirectory: root), now: { Fixed.instant })
        XCTAssertFalse(relaunched.isBirthdayPresentationPending)
        XCTAssertEqual(relaunched.greeting, "Assalamu Alaikum, Hamna Tameez 🌷")
    }

    func testSkippingKeepsTheDefaultNameAndIsNotShownAgain() async throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        AppModel(dataStack: LocalDataStack(rootDirectory: root)).completeBirthdayPresentation(.skipped)

        let relaunched = AppModel(dataStack: LocalDataStack(rootDirectory: root))
        XCTAssertFalse(relaunched.isBirthdayPresentationPending)
        XCTAssertEqual(relaunched.displayName, "Hamna")
    }

    func testPresentationIsDismissedEvenWhenSavingFails() async throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        try Data().write(to: stack.privateStore.directory)

        let model = AppModel(dataStack: stack)
        model.completeBirthdayPresentation(.finished, choosing: .full)

        XCTAssertFalse(model.isBirthdayPresentationPending)
        XCTAssertEqual(model.displayName, "Hamna Tameez", "the choice still applies for this session")
        XCTAssertNotNil(model.lastStorageError)
    }

    func testCorruptedNameFileFallsBackToTheDefaultAndIsReportedAsAReadFailure() async throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let url = stack.privateStore.fileURL(for: NamePreference.self)
        try FileManager.default.createDirectory(at: stack.privateStore.directory, withIntermediateDirectories: true)
        let garbage = Data("{ not json".utf8)
        try garbage.write(to: url)

        let model = AppModel(dataStack: stack)

        XCTAssertEqual(model.displayName, "Hamna")
        XCTAssertEqual(model.lastStorageError, .corrupted(recordKey: NamePreference.recordKey))
        XCTAssertEqual(model.lastStorageError?.isReadFailure, true)
        XCTAssertEqual(try Data(contentsOf: url), garbage, "loading never overwrites the file")
    }

    func testNameChangesApplyImmediatelyAndPersist() async throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let model = AppModel(dataStack: LocalDataStack(rootDirectory: root))
        model.completeBirthdayPresentation(.skipped)

        model.updateNamePreference(try .custom("Hamna Jaan"))
        XCTAssertEqual(model.greeting, "Assalamu Alaikum, Hamna Jaan 🌷")
        XCTAssertEqual(AppModel(dataStack: LocalDataStack(rootDirectory: root)).displayName, "Hamna Jaan")
    }

    func testErasingAllDataNeverBringsTheAttributionBack() async throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let model = AppModel(dataStack: stack, now: { Fixed.instant })
        model.completeBirthdayPresentation(.skipped, choosing: try .custom("Hamna Jaan"))
        try stack.sharedStore.save(TogetherLedger())

        model.eraseAllData()

        XCTAssertEqual(model.displayName, "Hamna")
        XCTAssertFalse(model.isBirthdayPresentationPending)
        XCTAssertNil(model.lastStorageError)
        XCTAssertEqual(try stack.inventory().files.map(\.relativePath), ["Private/onboarding.birthday-presentation.json"])
        XCTAssertEqual(
            try stack.privateStore.load(BirthdayPresentationRecord.self),
            BirthdayPresentationRecord(outcome: .skipped, completedAt: Fixed.instant),
            "the presentation is recorded exactly as it was"
        )
        let relaunched = AppModel(dataStack: LocalDataStack(rootDirectory: root))
        XCTAssertFalse(relaunched.isBirthdayPresentationPending)
        XCTAssertEqual(relaunched.displayName, "Hamna")
    }

    func testErasingBeforeThePresentationRanLeavesItPending() async throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let model = AppModel(dataStack: stack)

        model.eraseAllData()

        XCTAssertTrue(model.isBirthdayPresentationPending)
        XCTAssertTrue(try stack.inventory().isEmpty)
    }
}
