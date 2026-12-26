// Packages/DeenBuddyKit/Tests/DeenBuddyKitTests/FoundationRecoveryTests.swift
import Foundation
import XCTest
@testable import DeenBuddyKit

final class FoundationRecoveryTests: XCTestCase {
    func testPersistentRootPreparationFailsAndCanRecoverAtTheSamePath() throws {
        let parent = try makeTemporaryRoot()
        defer { removeTemporaryRoot(parent) }
        let root = parent.appendingPathComponent("Persistent")
        let stack = LocalDataStack(rootDirectory: root)
        try Data().write(to: root)

        XCTAssertThrowsError(try stack.prepareRoot())
        try FileManager.default.removeItem(at: root)
        XCTAssertNoThrow(try stack.prepareRoot())
        XCTAssertEqual(stack.privateStore.directory.deletingLastPathComponent().path, root.path)
    }

    @MainActor
    func testFailedGiftSavePreventsDeletionAndCanBeRetried() async throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let model = AppModel(dataStack: stack, now: { Fixed.instant })
        try Data().write(to: stack.privateStore.directory)
        let shared = TogetherLedger()
        try stack.sharedStore.save(shared)

        model.completeBirthdayPresentation(.skipped)
        XCTAssertFalse(model.isBirthdayPresentationPending)
        XCTAssertTrue(model.canRetryStorage)

        model.eraseAllData()
        XCTAssertEqual(try stack.sharedStore.load(TogetherLedger.self), shared)
        XCTAssertNotNil(model.lastStorageError)

        try FileManager.default.removeItem(at: stack.privateStore.directory)
        model.retryStorage()
        XCTAssertFalse(model.canRetryStorage)
        model.eraseAllData()

        XCTAssertNil(try stack.sharedStore.load(TogetherLedger.self))
        XCTAssertEqual(try stack.privateStore.load(BirthdayPresentationRecord.self)?.outcome, .skipped)
        XCTAssertFalse(AppModel(dataStack: stack).isBirthdayPresentationPending)
    }

    @MainActor
    func testEraseNeverRewritesAnExistingGiftMarker() async throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let model = AppModel(dataStack: stack, now: { Fixed.instant })
        model.completeBirthdayPresentation(.finished)
        let url = stack.privateStore.fileURL(for: BirthdayPresentationRecord.self)
        let original = try Data(contentsOf: url)
        let stamp = Date(timeIntervalSince1970: 1_000_000)
        try FileManager.default.setAttributes([.modificationDate: stamp], ofItemAtPath: url.path)
        try stack.privateStore.save(NamePreference.full)

        model.eraseAllData()
        model.eraseAllData()

        XCTAssertEqual(try Data(contentsOf: url), original)
        XCTAssertEqual(try FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date, stamp)
        XCTAssertNil(try stack.privateStore.load(NamePreference.self))
    }

    @MainActor
    func testThemeAndAllExperienceChoicesPersistIndependently() async throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let model = AppModel(dataStack: stack)
        XCTAssertEqual(model.theme, .warmIvory)
        XCTAssertEqual(model.experience, .deenBuddy)

        model.selectTheme(.nightSanctuary)
        for experience in Experience.allCases {
            model.selectExperience(experience)
            let relaunched = AppModel(dataStack: stack)
            XCTAssertEqual(relaunched.theme, .nightSanctuary)
            XCTAssertEqual(relaunched.experience, experience)
        }
        model.selectTheme(.warmIvory)
        XCTAssertEqual(AppModel(dataStack: stack).experience, .personalStudio)
    }

    @MainActor
    func testFailedAppearanceWriteDoesNotDisplayAnUnsavedSelection() async throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let model = AppModel(dataStack: stack)
        try Data().write(to: stack.privateStore.directory)

        model.selectTheme(.nightSanctuary)
        model.selectExperience(.focus)
        XCTAssertEqual(model.theme, .warmIvory)
        XCTAssertEqual(model.experience, .deenBuddy)
        XCTAssertNotNil(model.lastStorageError)
    }
    @MainActor
    func testTourReplaysAfterEraseWhileGiftStaysCompleted() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let fresh = AppModel(dataStack: stack)
        XCTAssertTrue(fresh.isBirthdayPresentationPending)
        XCTAssertTrue(fresh.isAppTourPending)
        fresh.completeBirthdayPresentation(.finished)
        fresh.completeAppTour()
        let reopened = AppModel(dataStack: stack)
        XCTAssertFalse(reopened.isAppTourPending)
        XCTAssertFalse(reopened.isBirthdayPresentationPending)
        XCTAssertTrue(reopened.eraseAllData())
        XCTAssertTrue(reopened.isAppTourPending)
        XCTAssertFalse(reopened.isBirthdayPresentationPending)
        let afterReset = AppModel(dataStack: stack)
        XCTAssertTrue(afterReset.isAppTourPending)
        XCTAssertFalse(afterReset.isBirthdayPresentationPending)
    }

}
