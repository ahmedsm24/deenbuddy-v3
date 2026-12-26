// Packages/DeenBuddyKit/Tests/DeenBuddyKitTests/PersonalReadingTests.swift
import Foundation
import XCTest
@testable import DeenBuddyKit

final class PersonalReadingTests: XCTestCase {
    func testBundledCorpusPairsAllVersesWithEnglish() throws {
        let corpus = try QuranCorpus.bundled()
        XCTAssertEqual(corpus.surahs.map(\.id), Array(1...114))
        XCTAssertEqual(corpus.surahs.map(\.verseCount).reduce(0, +), 6236)
        for surah in corpus.surahs {
            let verses = corpus.verses(in: surah)
            XCTAssertEqual(verses.map(\.id.surah), Array(repeating: surah.id, count: surah.verseCount))
            XCTAssertEqual(verses.map(\.id.verse), Array(1...surah.verseCount))
            XCTAssertTrue(verses.allSatisfy { !$0.arabic.isEmpty && !$0.translation.isEmpty })
        }
        let opening = try XCTUnwrap(corpus.surahs.first)
        XCTAssertEqual(opening.arabic, "الفاتحة")
        XCTAssertTrue(try XCTUnwrap(corpus.verses(in: opening).first).translation.hasPrefix("In the name of Allah"))
    }

    func testQuranReadingAndBookmarksRemainPrivateAcrossRelaunch() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let store = LocalDataStack(rootDirectory: root).privateStore
        let verse = QuranVerseID(surah: 114, verse: 6)
        var state = QuranReading(lastRead: verse)
        state.toggleBookmark(verse)
        try store.save(state)
        var loaded = try XCTUnwrap(LocalDataStack(rootDirectory: root).privateStore.load(QuranReading.self))
        XCTAssertEqual(loaded.lastRead, verse)
        XCTAssertEqual(loaded.bookmarks, [verse])
        loaded.toggleBookmark(verse)
        XCTAssertTrue(loaded.bookmarks.isEmpty)
    }

    func testDhikrCompletesOnlyOncePerCounterAndPersists() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let store = LocalDataStack(rootDirectory: root).privateStore
        var progress = DhikrProgress()
        for _ in 1...35 { progress.increment() }
        XCTAssertEqual(progress.count, 33)
        XCTAssertEqual(progress.completedSessions, 1)
        try store.save(progress)
        progress = try XCTUnwrap(LocalDataStack(rootDirectory: root).privateStore.load(DhikrProgress.self))
        XCTAssertEqual(progress.completedSessions, 1)
        progress.selectTarget(.oneHundred)
        XCTAssertEqual(progress.count, 0)
        XCTAssertEqual(progress.target, .oneHundred)
        progress.increment()
        progress.reset()
        XCTAssertEqual(progress.count, 0)
        XCTAssertEqual(progress.completedSessions, 1)
    }
}

extension PersonalReadingTests {
    func testJournalAndMomentEditsAndDeletionStayInPrivateStore() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        var journal = try PrivateEntry(kind: .journal, title: "Journal", body: "Only mine.", now: Fixed.instant)
        let moment = try PrivateEntry(kind: .moment, title: "Milestone", body: "A small win.", now: Fixed.instant)
        var entries = PrivateEntries(entries: [journal, moment])
        try journal.revise(title: "Revised", body: "Only mine.", now: Fixed.instant.addingTimeInterval(1))
        entries.save(journal)
        try stack.privateStore.save(entries)
        var loaded = try XCTUnwrap(stack.privateStore.load(PrivateEntries.self))
        XCTAssertEqual(loaded.entries(of: .journal), [journal])
        XCTAssertEqual(loaded.entries(of: .moment), [moment])
        loaded.remove(journal.id)
        try stack.privateStore.save(loaded)
        XCTAssertEqual(try stack.privateStore.load(PrivateEntries.self)?.entries, [moment])
        XCTAssertTrue(stack.sharedStore.storedRecordKeys().isEmpty)
    }

    func testInventoryAndExportRejectLinksOutsideTheDataRoot() throws {
        let parent = try makeTemporaryRoot()
        defer { removeTemporaryRoot(parent) }
        let root = parent.appendingPathComponent("records", isDirectory: true)
        let stack = LocalDataStack(rootDirectory: root)
        let external = parent.appendingPathComponent("outside.txt")
        try Data("outside content".utf8).write(to: external)
        try stack.prepareRoot()
        try FileManager.default.createSymbolicLink(at: root.appendingPathComponent("linked.txt"), withDestinationURL: external)
        XCTAssertThrowsError(try stack.inventory())
        XCTAssertThrowsError(try stack.exportDocument(exportedAt: Fixed.instant))
    }
}

extension PersonalReadingTests {
    func testQuranicDuaReferencesResolveToTheirFullVerseRanges() throws {
        let corpus = try QuranCorpus.bundled()
        XCTAssertEqual(Set(QuranicDua.entries.map(\.category)), Set(DuaCategory.allCases))
        XCTAssertEqual(Set(QuranicDua.entries.map(\.id)).count, QuranicDua.entries.count)
        for dua in QuranicDua.entries {
            XCTAssertEqual(dua.verses(in: corpus).map(\.id.verse), Array(dua.range), dua.reference)
            XCTAssertTrue(dua.verses(in: corpus).allSatisfy { $0.id.surah == dua.surah }, dua.reference)
        }
    }

    func testDuaFavoritesAndReminderPreferencePersistPrivately() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let dua = try XCTUnwrap(QuranicDua.entries.first)
        var favorites = DuaFavorites()
        favorites.toggle(dua.id)
        let reminder = ReminderPreference(enabled: true, time: try XCTUnwrap(ReminderTime(hour: 20, minute: 15)))
        try stack.privateStore.save(favorites)
        try stack.privateStore.save(reminder)
        XCTAssertEqual(try stack.privateStore.load(DuaFavorites.self)?.ids, [dua.id])
        XCTAssertEqual(try stack.privateStore.load(ReminderPreference.self), reminder)
        XCTAssertTrue(stack.sharedStore.storedRecordKeys().isEmpty)
    }
}
