// Packages/DeenBuddyKit/Tests/DeenBuddyKitTests/TogetherSyncStateTests.swift
import Foundation
import XCTest
@testable import DeenBuddyKit

final class TogetherSyncStateTests: XCTestCase {
    private let owner = "00000000-0000-4000-8000-000000000001"
    private let peer = "00000000-0000-4000-8000-000000000002"
    private let pairId = "00000000-0000-4000-8000-000000000003"
    private let pin = "local-test-fingerprint"

    private func pair(_ revision: Int, categories: [String] = ["habits"]) throws -> TogetherPair {
        let data = try JSONSerialization.data(withJSONObject: [
            "id": pairId, "state": "active", "revision": revision, "ownerId": owner, "peerId": peer,
            "fingerprint": pin, "verified": true, "myConsent": categories, "effectiveConsent": categories
        ])
        return try JSONDecoder().decode(TogetherPair.self, from: data)
    }

    private func ready() throws -> TogetherSyncState {
        var state = TogetherSyncState(accountId: owner)
        try state.reconcile(pair(6))
        try state.pin(pin)
        return state
    }

    func testOutboxSurvivesDiskRelaunchAndDropsOnConsentRevision() throws {
        var state = try ready()
        let upload = TogetherUpload(eventId: UUID().uuidString.lowercased(), category: .habits, revision: 6, sealed: "opaque-ciphertext")
        try state.enqueue(upload)
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let store = LocalDataStack(rootDirectory: root).sharedStore
        try store.save(state)
        let raw = try Data(contentsOf: store.fileURL(for: TogetherSyncState.self))
        XCTAssertFalse(String(decoding: raw, as: UTF8.self).contains("journal"))
        state = try XCTUnwrap(store.load(TogetherSyncState.self))
        XCTAssertEqual(state.outbox, [upload])
        XCTAssertEqual(try state.reconcile(pair(7, categories: [])), 1)
        XCTAssertTrue(state.outbox.isEmpty)
        XCTAssertThrowsError(try state.enqueue(upload))
    }

    func testDisconnectClearsCacheAndDisablesOutbox() throws {
        var state = try ready()
        let envelope = TogetherEnvelope(cursor: 1, eventId: UUID().uuidString.lowercased(), authorId: peer,
                                        category: .habits, revision: 6, sealed: "sealed")
        try state.apply(TogetherSyncPage(revision: 6, reset: true, cursor: 1, hasMore: false, events: [envelope]))
        XCTAssertEqual(state.envelopes, [envelope])
        state.scheduleDisconnect()
        XCTAssertTrue(state.pendingDisconnect)
        XCTAssertFalse(state.canRelay)
        XCTAssertTrue(state.envelopes.isEmpty)
        XCTAssertEqual(state.cursor, 0)
        try state.reconcile(nil)
        XCTAssertNil(state.pair)
        XCTAssertNil(state.pinnedFingerprint)
    }

    func testSyncPageRejectsUnauthorizedActorAndCursorWithoutMutatingState() throws {
        var state = try ready()
        let before = state
        let event = TogetherEnvelope(cursor: 4, eventId: UUID().uuidString.lowercased(), authorId: "unpaired",
                                     category: .habits, revision: 6, sealed: "sealed")
        XCTAssertThrowsError(try state.apply(.init(revision: 6, reset: true, cursor: 4, hasMore: false, events: [event])))
        XCTAssertThrowsError(try state.apply(.init(revision: 6, reset: true, cursor: 9, hasMore: false, events: [])))
        XCTAssertEqual(state, before)
    }

    func testPartnerAcceptsChallengeAndBothParticipantsDetermineStreak() throws {
        let today = try XCTUnwrap(LogicalDay(year: 2026, month: 11, day: 7))
        let id = UUID().uuidString.lowercased()
        let first = today.adding(days: -2)
        let starts = today.adding(days: -1)
        func event(_ author: String, _ action: TogetherAction) -> TogetherActivity.Event {
            .init(id: UUID().uuidString.lowercased(), authorId: author, action: action)
        }
        var events: [TogetherActivity.Event] = [
            .init(id: id, authorId: owner, action: .proposal(title: "Read Quran", category: .challenges, starts: first, days: 7)),
            event(owner, .accept(proposalId: id, category: .challenges, day: first)),
            event(peer, .accept(proposalId: id, category: .challenges, day: starts))
        ]
        for day in [first, starts, today] {
            for author in [owner, peer] {
                let checkIn = event(author, .checkIn(proposalId: id, category: .challenges, day: day))
                events += [checkIn, checkIn]
            }
        }
        events.append(event("stranger", .encouragement(.thinkingOfYou)))
        let activity = TogetherActivity(events: events, participants: [owner, peer], today: today)
        let item = try XCTUnwrap(activity.items.first)
        XCTAssertEqual(item.starts, starts)
        XCTAssertEqual(item.jointDays, 2)
        XCTAssertEqual(item.streak(through: today), 2)
        XCTAssertFalse(item.canCheckIn(starts.adding(days: 7)))
        XCTAssertTrue(activity.encouragement.isEmpty)
    }

    func testOutboundWireHasOnlyTheTypedActionAndRelayEnvelope() throws {
        let action = TogetherAction.encouragement(.keepGoing)
        let actionData = try JSONEncoder().encode(action)
        let fields = try XCTUnwrap(JSONSerialization.jsonObject(with: actionData) as? [String: Any])
        XCTAssertEqual(Set(fields.keys), ["encouragement"])
        let upload = TogetherUpload(eventId: "id", category: .encouragement, revision: 6, sealed: "ciphertext")
        let envelope = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(upload)) as? [String: Any])
        XCTAssertEqual(Set(envelope.keys), ["eventId", "category", "revision", "sealed", "anchor"])
    }
}
