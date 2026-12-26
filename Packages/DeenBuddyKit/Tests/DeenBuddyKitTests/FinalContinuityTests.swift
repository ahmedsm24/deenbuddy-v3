// Packages/DeenBuddyKit/Tests/DeenBuddyKitTests/FinalContinuityTests.swift
import Foundation
import XCTest
@testable import DeenBuddyKit

final class FinalContinuityTests: XCTestCase {
    func testImportedQuranProgressIsChapterLevelAndHasNoStreamingURL() throws {
        let chapter = try XCTUnwrap(QuranCorpus.bundled().surahs.first(where: { $0.id == 19 }))
        var listening = QuranListening()
        let verse = QuranVerseID(surah: 19, verse: 5)
        listening.move(to: verse, scope: .verse)
        listening.select(.imported)
        XCTAssertEqual(listening.verse, .init(surah: 19, verse: 1))
        XCTAssertEqual(listening.scope, .surah)
        listening.move(to: verse, scope: .verse)
        XCTAssertEqual(listening.verse?.verse, 1)
        XCTAssertEqual(listening.scope, .surah)
        XCTAssertNil(QuranReciter.imported.recording(for: verse, in: chapter))

        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let store = LocalDataStack(rootDirectory: root).privateStore
        listening.seconds = 31
        try store.save(listening)
        XCTAssertEqual(try store.load(QuranListening.self), listening)
    }

    func testImportedAudioIsListedWithoutIncludingItsBytesInExport() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let url = try XCTUnwrap(QuranImport.fileURL(for: 19, in: stack.privateStore.directory))
        let staged = root.appendingPathComponent("staged.mp3")
        let bytes = Data([0x01, 0x02, 0x03])
        try bytes.write(to: staged)
        try stack.privateStore.installQuranAudio(staged, for: 19)
        XCTAssertEqual(try Data(contentsOf: url), bytes)
        let inventory = try stack.inventory()
        XCTAssertEqual(inventory.files.count, 1)
        XCTAssertTrue(inventory.files.first?.isImportedQuranAudio == true)
        XCTAssertTrue(inventory.unrecognizedFiles.isEmpty)
        let document = try XCTUnwrap(JSONSerialization.jsonObject(with: stack.exportDocument(exportedAt: Date())) as? [String: Any])
        let files = try XCTUnwrap(document["files"] as? [[String: Any]])
        XCTAssertEqual(files.first?["contentIncluded"] as? Bool, false)
        XCTAssertNil(files.first?["contentBase64"])
        XCTAssertNil(QuranImport.fileURL(for: 115, in: stack.privateStore.directory))
        XCTAssertFalse(QuranImport.isImportedAudio(path: "Private/QuranAudio/019.mp3"))
        XCTAssertFalse(QuranImport.isImportedAudio(path: "Shared/QuranAudio/19.mp3"))
        try stack.deleteAllData(preservingBirthdayCompletion: true)
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
    }

    func testOldBookmarksUpgradeAndRemainIndependentOfAudioAndReading() throws {
        let old = Data(#"{"bookmarks":[{"surah":1,"verse":2}],"lastRead":{"surah":2,"verse":3}}"#.utf8)
        var reading = try JSONDecoder().decode(QuranReading.self, from: old)
        XCTAssertNil(reading.lastReadAt)
        let mark = QuranVerseID(surah: 1, verse: 2)
        XCTAssertEqual(reading.bookmarks, [mark])
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let store = LocalDataStack(rootDirectory: root).privateStore
        var audio = QuranListening()
        audio.move(to: .init(surah: 114, verse: 6), scope: .surah)
        audio.speed = 1.25
        audio.seconds = 4.5
        reading.markRead(.init(surah: 94, verse: 5), at: Date(timeIntervalSince1970: 100))
        try store.save(reading)
        try store.save(audio)
        let reopened = LocalDataStack(rootDirectory: root).privateStore
        XCTAssertEqual(try reopened.load(QuranReading.self), reading)
        XCTAssertEqual(try reopened.load(QuranListening.self), audio)
        audio.select(.minshawi)
        XCTAssertEqual(audio.verse, .init(surah: 114, verse: 6))
        XCTAssertEqual(audio.seconds, 0)
        XCTAssertEqual(audio.speed, 1.25)
        try reopened.save(audio)
        XCTAssertEqual(try reopened.load(QuranReading.self)?.bookmarks, [mark])
    }

    func testAudioUsesExactVerseAndRejectsInvalidVerse() throws {
        let corpus = try QuranCorpus.bundled()
        let chapter = try XCTUnwrap(corpus.surahs.last)
        let good = try XCTUnwrap(QuranReciter.minshawi.recording(for: .init(surah: 114, verse: 6), in: chapter))
        XCTAssertEqual(good.host, "everyayah.com")
        XCTAssertEqual(good.lastPathComponent, "114006.mp3")
        XCTAssertNil(QuranReciter.husary.recording(for: .init(surah: 114, verse: 7), in: chapter))
        XCTAssertNil(QuranReciter.husary.recording(for: .init(surah: 113, verse: 6), in: chapter))
    }

    func testMemoryRequiresApprovalSupportsEditsAndCanBeDeleted() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let now = Date(timeIntervalSince1970: 300000)
        var memory = CompanionMemory()
        let fact = try XCTUnwrap(CompanionMemory.Entry(category: .silver, text: "Silver is my cat", date: now))
        let observation = try XCTUnwrap(CompanionMemory.Entry(category: .wellbeing, text: "Silver was tired", date: now))
        XCTAssertNil(try stack.privateStore.load(CompanionMemory.self))
        XCTAssertTrue(memory.context(for: "How is Silver?", intent: .everyday).isEmpty)
        XCTAssertTrue(memory.approve(fact))
        XCTAssertTrue(memory.approve(observation))
        XCTAssertTrue(memory.context(for: "How is Silver?", intent: .everyday).isEmpty)
        memory.enabled = true
        try stack.privateStore.save(memory)
        memory = try XCTUnwrap(LocalDataStack(rootDirectory: root).privateStore.load(CompanionMemory.self))
        XCTAssertTrue(memory.context(for: "Hi", intent: .greeting, now: now).isEmpty)
        XCTAssertEqual(memory.context(for: "Silver", intent: .everyday, now: now).count, 2)
        XCTAssertEqual(memory.context(for: "Silver", intent: .everyday, now: now.addingTimeInterval(200000)).count, 1)
        let edit = try XCTUnwrap(CompanionMemory.Entry(id: fact.id, category: .silver, text: "Silver is my senior cat", date: now))
        XCTAssertTrue(memory.approve(edit))
        let context = memory.context(for: "Silver", intent: .everyday, now: now)
        let prompt = CompanionAnswer.prompt(question: "Silver", mode: .reflection, previous: nil, evidence: [], personalContext: context)
        XCTAssertTrue(prompt.contains("Silver is my senior cat"))
        memory.remove(fact.id)
        XCTAssertFalse(memory.context(for: "Silver", intent: .everyday, now: now).joined().contains("senior cat"))
        memory.enabled = false
        let prior = CompanionConversation.Turn(mode: .reflection, question: "How can I relax?", answer: "Spend time with your senior cat.",
            references: [], usedMemory: true)
        let nextPrompt = CompanionAnswer.prompt(question: "Tell me more", mode: .reflection, previous: prior, evidence: [])
        XCTAssertFalse(nextPrompt.contains("senior cat"))
        XCTAssertTrue(memory.context(for: "Silver", intent: .everyday, now: now).isEmpty)
        XCTAssertTrue(stack.sharedStore.storedRecordKeys().isEmpty)
        try stack.privateStore.delete(CompanionMemory.self)
        XCTAssertNil(try stack.privateStore.load(CompanionMemory.self))
    }

    func testInvitationLinksOnlyAcceptConfiguredOriginAndDebugScheme() throws {
        let invite = try XCTUnwrap(TogetherInvitation(String(repeating: "A", count: 43)))
        let host = "example.org"
        let universal = try XCTUnwrap(invite.shareURL(host: host, allowDevelopment: false))
        XCTAssertEqual(TogetherInvitation.parse(universal, host: host, allowDevelopment: false), invite)
        XCTAssertNil(TogetherInvitation.parse(universal, host: "example.net", allowDevelopment: false))
        XCTAssertNil(TogetherInvitation.parse(universal, host: nil, allowDevelopment: true))
        XCTAssertNil(universal.query)
        let debug = try XCTUnwrap(invite.shareURL(host: nil, allowDevelopment: true))
        XCTAssertNil(TogetherInvitation.parse(debug, host: nil, allowDevelopment: false))
        XCTAssertEqual(TogetherInvitation.parse(debug, host: nil, allowDevelopment: true), invite)
        XCTAssertNil(invite.shareURL(host: nil, allowDevelopment: false))
        XCTAssertNil(TogetherInvitation("not-a-token"))
    }
}
