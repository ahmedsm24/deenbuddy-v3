// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Together/TogetherSyncState.swift
import Foundation

public enum TogetherCategory: String, Codable, CaseIterable, Hashable, Sendable {
    case habits, challenges, encouragement

    public var title: String { rawValue.capitalized }
}

public struct TogetherPair: Codable, Equatable, Sendable {
    public enum State: String, Codable, Sendable { case invited, verifying, active, revoked }
    public let id: String
    public let state: State
    public let revision: Int
    public let ownerId: String
    public let peerId: String?
    public let ownerKey: String?
    public let peerKey: String?
    public let fingerprint: String?
    public let verified: Bool
    public let myConsent: [TogetherCategory]
    public let effectiveConsent: [TogetherCategory]
    public let expiresAt: Int?

    public func includes(_ account: String) -> Bool { account == ownerId || account == peerId }
}

public struct TogetherUpload: Codable, Equatable, Identifiable, Sendable {
    public let eventId: String
    public let category: TogetherCategory
    public let revision: Int
    public let sealed: String
    public let anchor: Bool
    public var id: String { eventId }

    public init(eventId: String, category: TogetherCategory, revision: Int, sealed: String, anchor: Bool = false) {
        self.eventId = eventId
        self.category = category
        self.revision = revision
        self.sealed = sealed
        self.anchor = anchor
    }
}

public struct TogetherEnvelope: Codable, Equatable, Sendable {
    public let cursor: Int
    public let eventId: String
    public let authorId: String
    public let category: TogetherCategory
    public let revision: Int
    public let sealed: String
    public let anchor: Bool

    public init(cursor: Int, eventId: String, authorId: String, category: TogetherCategory, revision: Int, sealed: String, anchor: Bool = false) {
        self.cursor = cursor
        self.eventId = eventId
        self.authorId = authorId
        self.category = category
        self.revision = revision
        self.sealed = sealed
        self.anchor = anchor
    }
}

public struct TogetherSyncPage: Codable, Equatable, Sendable {
    public let revision: Int
    public let reset: Bool
    public let cursor: Int
    public let hasMore: Bool
    public let events: [TogetherEnvelope]

    public init(revision: Int, reset: Bool, cursor: Int, hasMore: Bool, events: [TogetherEnvelope]) {
        self.revision = revision
        self.reset = reset
        self.cursor = cursor
        self.hasMore = hasMore
        self.events = events
    }
}

/// Only opaque metadata and sealed data are persisted. The device key and
/// session are kept separately in the app's device-only Keychain.
public struct TogetherSyncState: SharedRecord, Equatable {
    public enum Failure: Error { case wrongPair, invalidPage, invalidUpload, outboxFull }
    public static let recordKey = "together.sync"
    public static let schemaVersion = 1
    public static let dataCategories = DataCategoryCatalog.sharedCategories

    public let accountId: String
    public private(set) var pair: TogetherPair?
    public private(set) var pinnedFingerprint: String?
    public private(set) var pendingDisconnect = false
    public private(set) var cursor = 0
    public private(set) var cachedRevision: Int?
    public private(set) var envelopes: [TogetherEnvelope] = []
    public private(set) var outbox: [TogetherUpload] = []

    public init(accountId: String) { self.accountId = accountId }

    /// A revision change invalidates pending writes created under old consent.
    @discardableResult
    public mutating func reconcile(_ next: TogetherPair?) throws -> Int {
        if let next, !next.includes(accountId) { throw Failure.wrongPair }
        let previousCount = outbox.count
        if next == nil || next?.state == .revoked || pair?.id != next?.id {
            pinnedFingerprint = nil
            pendingDisconnect = false
            clearRelay()
        } else if pair?.revision != next?.revision {
            clearRelay()
        }
        pair = next?.state == .revoked ? nil : next
        return previousCount - outbox.count
    }

    public mutating func pin(_ fingerprint: String) throws {
        guard let pair, pair.fingerprint == fingerprint,
              pinnedFingerprint == nil || pinnedFingerprint == fingerprint else { throw Failure.wrongPair }
        pinnedFingerprint = fingerprint
    }

    public var canRelay: Bool {
        guard let pair, let pinnedFingerprint else { return false }
        return pair.state == .active && pair.fingerprint == pinnedFingerprint && !pendingDisconnect
    }

    public mutating func enqueue(_ upload: TogetherUpload) throws {
        guard let pair, canRelay, pair.revision == upload.revision,
              pair.effectiveConsent.contains(upload.category),
              !outbox.contains(where: { $0.eventId == upload.eventId }) else { throw Failure.invalidUpload }
        guard outbox.count < 100 else { throw Failure.outboxFull }
        outbox.append(upload)
    }

    public mutating func acknowledge(_ eventId: String) {
        outbox.removeAll { $0.eventId == eventId }
    }

    public mutating func scheduleDisconnect() {
        pendingDisconnect = true
        clearRelay()
    }

    public mutating func apply(_ page: TogetherSyncPage) throws {
        guard let pair, canRelay, page.revision == pair.revision else { throw Failure.wrongPair }
        guard (page.reset || cachedRevision == page.revision), page.events.count <= 50 else { throw Failure.invalidPage }
        var preceding = page.reset ? 0 : cursor
        for event in page.events {
            guard event.cursor > preceding, event.revision > 0, event.revision <= page.revision,
                  pair.includes(event.authorId), pair.effectiveConsent.contains(event.category) else {
                throw Failure.invalidPage
            }
            preceding = event.cursor
        }
        guard preceding == page.cursor, !page.hasMore || !page.events.isEmpty else { throw Failure.invalidPage }
        let retainedCount = page.reset ? 0 : envelopes.count
        guard retainedCount + page.events.count <= 2_048 else { throw Failure.invalidPage }
        if page.reset { envelopes = [] }
        envelopes.append(contentsOf: page.events)
        cursor = page.cursor
        cachedRevision = page.revision
    }

    private mutating func clearRelay() {
        cursor = 0
        cachedRevision = nil
        envelopes = []
        outbox = []
    }
}
