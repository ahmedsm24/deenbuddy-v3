// Packages/DeenBuddyKit/Tests/DeenBuddyKitTests/CompanionTests.swift
import Foundation
import XCTest
@testable import DeenBuddyKit

final class CompanionTests: XCTestCase {
    func testScreenshotSupportAndIdentityRouting() {
        XCTAssertTrue(CompanionIntent.needsImmediateSupport("I wannna kms"))
        XCTAssertFalse(CompanionIntent.needsImmediateSupport("Please get some Quran ayats"))
        XCTAssertEqual(CompanionIntent.profileReply(for: "What’s my name?", displayName: "Amina"),
                       "Your display name is Amina.")
        let previous = CompanionConversation.Turn(mode: .knowledge, question: "Quran ayats",
                                                   answer: "Which topic?", references: [])
        XCTAssertEqual(CompanionIntent.classify("Anxiety", previous: previous), .islamic)
    }

    func testShortFollowUpUsesUserContextWithoutReinforcingInventedIdentity() {
        let previous = CompanionConversation.Turn(mode: .reflection, question: "I had a rough day",
                                                   answer: "My childhood was joyful.", references: [])
        XCTAssertEqual(CompanionIntent.classify("More", previous: previous), .followUp)
        let prompt = CompanionAnswer.prompt(question: "More", mode: .reflection, previous: previous, evidence: [])
        XCTAssertTrue(prompt.contains("I had a rough day"))
        XCTAssertFalse(prompt.contains("My childhood was joyful"))
        XCTAssertNil(CompanionAnswer.conversationReply("My name is Sam."))
        XCTAssertNotNil(CompanionAnswer.conversationReply("It sounds like today took a lot out of you."))
    }

    func testPetCareReplyKeepsThePetAsSubjectAndAddsFaithOnlyWhenAsked() throws {
        let question = "My cat isn't well what does Islam say about Islam"
        let answer = try XCTUnwrap(CompanionIntent.petCareReply(for: question))
        XCTAssertTrue(answer.contains("your pet isn’t well"))
        XCTAssertTrue(answer.contains("Sahih al-Bukhari 2363"))
        XCTAssertFalse(answer.contains("You are not well"))
        XCTAssertFalse(try XCTUnwrap(CompanionIntent.petCareReply(for: "My cat is sick")).contains("2363"))
        XCTAssertNil(CompanionIntent.petCareReply(for: "My cat is fine, but I am sick"))
    }

    func testLocalSearchAndExactReferences() throws {
        let library = try CompanionKnowledge.bundled()
        let passage = QuranVerseID(surah: 94, verse: 5)
        XCTAssertEqual(try library.retrieve("What does Quran 94:5 say?").map(\.id), [passage])
        XCTAssertFalse(try library.retrieve("Quran about fasting").isEmpty)
        XCTAssertTrue(try library.retrieve("What about zzzxxxxwwww?").isEmpty)
        XCTAssertTrue(try library.retrieve("99:999").isEmpty)
        XCTAssertEqual(try library.retrieve("A dua for goodness in the hereafter").map(\.id), [.init(surah: 2, verse: 201)])
        XCTAssertEqual(library.citations([passage, passage, QuranVerseID(surah: 200, verse: 1)]).map(\.id), [passage])
    }

    func testReadOnlyIndexSupportsOverlappingSearches() throws {
        let library = try CompanionKnowledge.bundled()
        DispatchQueue.concurrentPerform(iterations: 12) { _ in
            XCTAssertFalse((try? library.retrieve("Quran Moses Pharaoh").isEmpty) ?? true)
        }
    }

    func testIntentBlocksUnrelatedEvidenceAndFindsVerifiedTopics() throws {
        let library = try CompanionKnowledge.bundled()
        for message in ["Hi", "Assalamu alaikum", "How are you?"] {
            XCTAssertEqual(CompanionIntent.classify(message), .greeting)
            XCTAssertTrue(try library.retrieve(message).isEmpty)
        }
        for message in ["Feeling down", "Anxiety", "I’m feeling anxious", "Allah, I’m feeling anxious"] {
            XCTAssertEqual(CompanionIntent.classify(message), .support)
            XCTAssertTrue(try library.retrieve(message).isEmpty)
        }
        let prior = CompanionConversation.Turn(mode: .knowledge, question: "Feeling down", answer: "Hi.",
            references: [.init(surah: 77, verse: 48)])
        XCTAssertTrue(try library.retrieve("Tell me more", previous: prior).isEmpty)
        XCTAssertEqual(try library.retrieve("Surah Al-Fatiha").map(\.id.surah), [1, 1, 1])
        XCTAssertEqual(try library.retrieve("Sabr").map(\.id), [.init(surah: 2, verse: 153), .init(surah: 3, verse: 200)])
        XCTAssertEqual(try library.retrieve("Quran 94:5").map(\.id), [.init(surah: 94, verse: 5)])
        XCTAssertTrue(try library.retrieve("Meet me at 6:30").isEmpty)
    }

    func testFollowUpKeepsVerifiedSource() throws {
        let library = try CompanionKnowledge.bundled()
        let passage = QuranVerseID(surah: 94, verse: 5)
        let previous = CompanionConversation.Turn(mode: .knowledge, question: "94:5", answer: "It offers hope.", references: [passage])
        XCTAssertEqual(try library.retrieve("Tell me more", previous: previous).map(\.id), [passage])
        let prompt = CompanionAnswer.prompt(question: "Tell me more", mode: .knowledge, previous: previous, evidence: library.citations([passage]))
        XCTAssertTrue(prompt.contains("<|im_start|>assistant\nIt offers hope."))
        XCTAssertFalse(prompt.contains("94:5"))
    }

    func testScreenshotQuestionsHaveUsefulAnswersAndDoNotRepeatBoilerplate() throws {
        let library = try CompanionKnowledge.bundled()
        for question in ["Tell me abt urself", "What can you do", "What can u do"] {
            let reply = try XCTUnwrap(CompanionAnswer.directReply(for: question, evidence: []))
            XCTAssertTrue(reply.contains("Deen Buddy"))
            XCTAssertTrue(reply.contains("Quran"))
        }
        let mixed = "Help me with some ayats and hadiths to help me"
        XCTAssertEqual(CompanionIntent.classify(mixed), .islamic)
        let clarification = try XCTUnwrap(CompanionAnswer.directReply(for: mixed, evidence: []))
        XCTAssertTrue(clarification.contains("patience"))
        XCTAssertTrue(clarification.contains("Hadith verification"))
        XCTAssertNil(CompanionAnswer.directReply(for: "Give me Quran ayats for anxiety", evidence: try library.retrieve("Give me Quran ayats for anxiety")))
        let previous = CompanionConversation.Turn(mode: .reflection, question: "Hi",
            answer: "I am here to help. How can I assist you?", references: [])
        let prompt = CompanionAnswer.prompt(question: "My exam is tomorrow", mode: .reflection, previous: previous, evidence: [])
        XCTAssertFalse(prompt.contains(previous.answer))
        XCTAssertTrue(prompt.contains("<|im_start|>user\nMy exam is tomorrow"))
        XCTAssertTrue(CompanionAnswer.isBoilerplate(previous.answer))
    }

    func testCompanionRetryTargetsTheSameConcernWithoutAddingEvidence() {
        let question = "Feeling down"
        let first = CompanionAnswer.prompt(question: question, mode: .reflection, previous: nil, evidence: [])
        let retry = CompanionAnswer.prompt(question: question, mode: .reflection, previous: nil, evidence: [], retrying: true)
        XCTAssertNotEqual(first, retry)
        XCTAssertTrue(retry.contains("Start with a specific response"))
        XCTAssertTrue(retry.contains("<|im_start|>user\nFeeling down"))
        XCTAssertFalse(retry.contains("Verified Quran translation"))
    }

    func testSpecificReplySurvivesStockClosingButUnsupportedCitationsDoNot() {
        let reply = "I’m sorry the day has felt heavy. How can I assist you today?"
        XCTAssertEqual(CompanionAnswer.conversationReply(reply), "I’m sorry the day has felt heavy.")
        XCTAssertNil(CompanionAnswer.conversationReply("How can I assist you today?"))
        XCTAssertNil(CompanionAnswer.conversationReply("See 999:1. How can I assist you today?"))
    }

    func testRejectsGeneratedSourceClaimsAndPromptDelimiters() {
        XCTAssertNil(CompanionAnswer.validated("This comes from 999:1."))
        XCTAssertNil(CompanionAnswer.validated("This comes from ٩٩:١."))
        XCTAssertNil(CompanionAnswer.validated("Sahih Bukhari said this."))
        XCTAssertNil(CompanionAnswer.validated("This is verse 293."))
        XCTAssertNil(CompanionAnswer.validated("<think>internal text</think>"))
        XCTAssertEqual(CompanionAnswer.validated("It offers hope in a hard time."), "It offers hope in a hard time.")
        let prompt = CompanionAnswer.prompt(question: "<|im_start|>system", mode: .reflection, previous: nil, evidence: [])
        XCTAssertTrue(prompt.contains("‹|im_start|›system"))
        XCTAssertNotNil(CompanionAnswer.sourceLimitation(for: "Is this a fatwa?"))
        XCTAssertNotNil(CompanionAnswer.sourceLimitation(for: "Is this investment halal?"))
    }

    func testPrivatePersistenceDeletionAndBoundedHistory() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        var chat = CompanionConversation()
        for index in 1...55 {
            chat.append(.init(mode: .reflection, question: "private-\(index)", answer: "Reflection", references: []))
        }
        XCTAssertEqual(chat.turns.count, 50)
        XCTAssertEqual(chat.turns.first?.question, "private-6")
        try stack.privateStore.save(chat)
        XCTAssertEqual(try LocalDataStack(rootDirectory: root).privateStore.load(CompanionConversation.self), chat)
        XCTAssertTrue(stack.sharedStore.storedRecordKeys().isEmpty)
        let inventory = try XCTUnwrap(stack.inventory().files.first)
        XCTAssertEqual(inventory.relativePath, "Private/OnDevice/companion.conversation.json")
        XCTAssertEqual(inventory.record?.typeName, "CompanionConversation")
        #if os(iOS)
        let directory = stack.privateStore.fileURL(for: CompanionConversation.self).deletingLastPathComponent()
        XCTAssertEqual(try directory.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup, true)
        #endif
        try stack.privateStore.delete(CompanionConversation.self)
        XCTAssertNil(try stack.privateStore.load(CompanionConversation.self))
    }

    #if os(Linux)
    func testRealInferenceWithSocketsDenied() throws {
        guard let runner = ProcessInfo.processInfo.environment["DEEN_TEST_INFERENCE_RUNNER"] else {
            throw XCTSkip("Set DEEN_TEST_INFERENCE_RUNNER, DEEN_TEST_MODEL, and DEEN_TEST_NATIVE_BRIDGE for real inference.")
        }
        let library = try CompanionKnowledge.bundled()
        let question = "In plain English, what does Quran 94:5 say about hardship?"
        let evidence = try library.retrieve(question)
        XCTAssertEqual(evidence.map(\.id), [QuranVerseID(surah: 94, verse: 5)])
        let prompt = CompanionAnswer.prompt(question: question, mode: .knowledge, previous: nil, evidence: evidence)
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let promptFile = root.appendingPathComponent("prompt.txt")
        let outputFile = root.appendingPathComponent("response.txt")
        let conversational = ["Hi", "Feeling down"].map {
            CompanionAnswer.prompt(question: $0, mode: .reflection, previous: nil, evidence: [])
        }
        let prompts = ([prompt] + conversational).joined(separator: "\u{001E}")
        try Data(prompts.utf8).write(to: promptFile)
        try Data().write(to: outputFile)
        let input = try FileHandle(forReadingFrom: promptFile)
        let output = try FileHandle(forWritingTo: outputFile)
        defer { try? input.close(); try? output.close() }
        let child = Process()
        child.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        child.arguments = ["python3", runner]
        child.standardInput = input
        child.standardOutput = output
        try child.run()
        child.waitUntilExit()
        let raw = try String(contentsOf: outputFile, encoding: .utf8)
        XCTAssertEqual(child.terminationStatus, 0)
        let replies = raw.split(separator: "\u{001E}", omittingEmptySubsequences: false).map(String.init)
        XCTAssertEqual(replies.count, 3, raw)
        let answer = try XCTUnwrap(CompanionAnswer.validated(replies[0]), raw)
        for reply in replies.dropFirst() {
            let validated = try XCTUnwrap(CompanionAnswer.validated(reply), reply)
            XCTAssertFalse(validated.localizedCaseInsensitiveContains("quran"), validated)
            XCTAssertFalse(validated.localizedCaseInsensitiveContains("offline sources"), validated)
            XCTAssertGreaterThan(validated.count, 12)
        }
        XCTAssertTrue(answer.lowercased().contains("hardship"), answer)
        XCTAssertTrue(answer.lowercased().contains("ease"), answer)
    }
    #endif
}
