// DeenBuddy/Features/Together/TogetherController.swift
import Combine
import CryptoKit
import DeenBuddyKit
import Foundation

@MainActor
final class TogetherController: ObservableObject {
    @Published private(set) var session: TogetherHTTP.Session?
    @Published private(set) var state: TogetherSyncState?
    @Published private(set) var activity = TogetherActivity(events: [], participants: [], today: LogicalDay(date: Date(), timeZone: .gmt))
    @Published private(set) var invitation: String?
    @Published private(set) var challenge: String?
    @Published private(set) var busy = false
    @Published private(set) var notice: String?
    @Published private(set) var needsDiscard = false

    private let api: TogetherHTTP
    private let app: AppModel
    private let generation: UUID
    private var loaded = false
    private var keyPrefix: String { TogetherCrypto.base64url(Data(api.endpoint.absoluteString.utf8)) + ":" }

    var today: LogicalDay { LogicalDay(date: Date(), timeZone: .gmt) }
    var pair: TogetherPair? { state?.pair }
    var shareCount: Int { state?.outbox.count ?? 0 }
    var canRelay: Bool { state?.canRelay == true && currentKeyAvailable }

    private var currentKeyAvailable: Bool {
        guard let pair, let account = session?.accountId,
              let key = try? deviceKey(account, create: false),
              let fingerprint = try? TogetherCrypto.fingerprint(pair, account: account, key: key) else { return false }
        return fingerprint == state?.pinnedFingerprint
    }

    init(endpoint: URL, app: AppModel) {
        self.api = TogetherHTTP(endpoint: endpoint)
        self.app = app
        self.generation = app.dataGeneration
    }

    func load() async {
        if loaded {
            await refresh()
            return
        }
        loaded = true
        await perform {
            guard let bytes = try TogetherKeychain.read(keyPrefix + "session") else { return }
            let saved = try JSONDecoder().decode(TogetherHTTP.Session.self, from: bytes)
            session = saved
            try loadState(account: saved.accountId)
            try await synchronize()
        }
    }

    func prepareSignIn() async {
        await perform { challenge = try await api.challenge().nonce }
    }

    func finishSignIn(identityToken: String, code: String) async {
        guard let challenge else { return }
        self.challenge = nil
        await perform {
            let next = try await api.signIn(nonce: challenge, token: identityToken, code: code)
            guard TogetherAction.isCanonicalID(next.accountId) else { throw TogetherCrypto.Failure.invalidKey }
            guard app.dataGeneration == generation else { return }
            try TogetherKeychain.write(JSONEncoder().encode(next), as: keyPrefix + "session")
            session = next
            try loadState(account: next.accountId)
            try await synchronize()
        }
    }

    func signInOnThisPhone(enrollment: String = "") async {
        await perform {
            let keyName = keyPrefix + "device-auth-signing"
            let signing: P256.Signing.PrivateKey
            if let saved = try TogetherKeychain.read(keyName) {
                signing = try P256.Signing.PrivateKey(rawRepresentation: saved)
            } else {
                signing = P256.Signing.PrivateKey()
                try TogetherKeychain.write(signing.rawRepresentation, as: keyName)
            }
            let nonce = try await api.challenge().nonce
            let message = Data(("deenbuddy-device-auth-v1\n" + api.signingOrigin + "\n" + nonce).utf8)
            let proof = try signing.signature(for: message)
            let next = try await api.signInDevice(nonce: nonce,
                publicKey: TogetherCrypto.base64url(signing.publicKey.x963Representation),
                signature: TogetherCrypto.base64url(proof.rawRepresentation),
                enrollment: enrollment)
            guard TogetherAction.isCanonicalID(next.accountId) else { throw TogetherCrypto.Failure.invalidKey }
            guard app.dataGeneration == generation else { return }
            try TogetherKeychain.write(JSONEncoder().encode(next), as: keyPrefix + "session")
            session = next
            try loadState(account: next.accountId)
            try await synchronize()
        }
    }

    func signInCancelled() {
        challenge = nil
        notice = "Sign-in was cancelled or could not be completed."
    }

    func invite() async {
        guard let session else { return }
        await perform {
            let key = try deviceKey(session.accountId, create: true)
            let result = try await api.invite(session.token, key: TogetherCrypto.base64url(key.publicKey.x963Representation))
            try updatePair(result.pair)
            invitation = result.invitation
        }
    }

    func acceptInvitation(_ code: String) async {
        guard let session else { return }
        await perform {
            let key = try deviceKey(session.accountId, create: true)
            let result = try await api.accept(session.token, invitation: code.trimmingCharacters(in: .whitespacesAndNewlines),
                                              key: TogetherCrypto.base64url(key.publicKey.x963Representation))
            try updatePair(result.pair)
        }
    }

    func declineInvitation(_ code: String) async -> Bool {
        guard let session else { return false }
        var declined = false
        await perform {
            _ = try await api.decline(session.token, invitation: code)
            notice = "Invitation declined. You can continue using Deen Buddy as usual."
            declined = true
        }
        return declined
    }

    var safetyCode: String? {
        guard let pair, let account = session?.accountId,
              let key = try? deviceKey(account, create: false),
              let fingerprint = try? TogetherCrypto.fingerprint(pair, account: account, key: key),
              fingerprint == pair.fingerprint else { return nil }
        return fingerprint
    }

    func verifyPeer(code: String) async {
        guard let session, let pair, let safetyCode else { return }
        let candidate = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard candidate == safetyCode else {
            notice = "Safety codes do not match. Confirm the full code through a trusted channel before continuing."
            return
        }
        await perform {
            guard var next = state else { return }
            try next.pin(safetyCode)
            try commit(next)
            let result = try await api.verify(session.token, pair: pair, fingerprint: safetyCode)
            try updatePair(result.pair)
            try await synchronize()
        }
    }

    func setConsent(_ categories: Set<TogetherCategory>) async {
        guard let session, let pair, canRelay else { return }
        await perform {
            let ordered = TogetherCategory.allCases.filter(categories.contains)
            let result = try await api.consent(session.token, pair: pair, categories: ordered)
            try updatePair(result.pair)
            try await synchronize()
        }
    }

    @discardableResult
    func submit(_ action: TogetherAction) async -> Bool {
        guard let session, let pair, let pin = state?.pinnedFingerprint, canRelay else { return false }
        var queued = false
        await perform {
            guard var next = state else { return }
            let key = try deviceKey(session.accountId, create: false)
            try next.enqueue(TogetherCrypto.seal(action, pair: pair, account: session.accountId, pin: pin, key: key))
            try commit(next)
            queued = true
            try await synchronize()
        }
        return queued
    }

    func refresh() async {
        await perform { try await synchronize() }
    }

    func discardPending() async {
        await perform {
            guard var next = state else { return }
            for upload in next.outbox { next.acknowledge(upload.eventId) }
            try commit(next)
            needsDiscard = false
            try await synchronize()
        }
    }

    func eraseSharedHistory() async {
        guard let session, let pair, canRelay else { return }
        await perform {
            let result = try await api.erase(session.token, pair: pair)
            try updatePair(result.pair)
            try await synchronize()
        }
    }

    func disconnect() async {
        guard var next = state, next.pair != nil else { return }
        await perform {
            next.scheduleDisconnect()
            try commit(next)
            try await synchronize()
        }
    }

    func signOut() async {
        guard let session else { return }
        await perform {
            if state?.pair != nil {
                notice = "Disconnect the current pair before signing out."
                return
            }
            _ = try await api.signOut(session.token)
            try TogetherKeychain.remove(keyPrefix + "session")
            try TogetherKeychain.remove(keyPrefix + session.accountId)
            try app.togetherStore.delete(TogetherSyncState.self)
            self.session = nil
            state = nil
            invitation = nil
            refreshActivity()
        }
    }

    private func synchronize() async throws {
        guard let session else { return }
        if state == nil { try loadState(account: session.accountId) }
        let result = try await api.current(session.token)
        try updatePair(result.pair)
        guard let pair, let current = state else { return }
        if current.pendingDisconnect {
            _ = try await api.disconnect(session.token, pair: pair)
            try updatePair(nil)
            notice = "Disconnected. The service no longer shares this pairing."
            return
        }
        guard canRelay else { return }
        try await pullAll(session, pair: pair)
        guard state?.pair?.id == pair.id, state?.pair?.revision == pair.revision, state?.canRelay == true else { return }
        for upload in state?.outbox ?? [] {
            do {
                _ = try await api.push(session.token, pair: pair, upload: upload)
                if var next = state {
                    next.acknowledge(upload.eventId)
                    try commit(next)
                }
            } catch let error as TogetherHTTP.Failure where error.status == 409 {
                let fresh = try await api.current(session.token)
                try updatePair(fresh.pair)
                if state?.outbox.contains(upload) == true {
                    needsDiscard = true
                    notice = "A saved change conflicts with the shared history. You can discard pending changes and refresh."
                }
                return
            }
        }
        try await pullAll(session, pair: pair)
        needsDiscard = false
    }

    private func pullAll(_ session: TogetherHTTP.Session, pair: TogetherPair) async throws {
        defer { refreshActivity() }
        for _ in 0..<42 {
            guard var next = state else { return }
            let page = try await api.pull(session.token, pair: pair, revision: next.cachedRevision, cursor: next.cursor)
            if page.revision != pair.revision {
                try updatePair(try await api.current(session.token).pair)
                notice = "Sharing settings changed. Refresh to load the latest shared history."
                return
            }
            try next.apply(page)
            try commit(next, refresh: false)
            if !page.hasMore { return }
        }
        notice = "There is more shared history. Refresh to continue."
    }

    private func loadState(account: String) throws {
        let persisted = try app.togetherStore.load(TogetherSyncState.self)
        state = persisted?.accountId == account ? persisted : TogetherSyncState(accountId: account)
        refreshActivity()
    }

    private func updatePair(_ pair: TogetherPair?) throws {
        guard let session else { return }
        if let pair, !TogetherAction.isCanonicalID(pair.id) { throw TogetherCrypto.Failure.invalidKey }
        var next = state ?? TogetherSyncState(accountId: session.accountId)
        let oldPair = next.pair?.id
        let oldRevision = next.pair?.revision
        let discarded = try next.reconcile(pair)
        if oldPair != nil, next.pair == nil {
            // Clear in-memory access even if protected storage became unavailable.
            state = next
            refreshActivity()
            try TogetherKeychain.remove(keyPrefix + session.accountId)
        }
        try commit(next)
        if oldPair != next.pair?.id || next.pair?.state != .invited { invitation = nil }
        if oldRevision != next.pair?.revision { needsDiscard = false }
        if discarded > 0 { notice = "Sharing changed. Unsynced changes from the previous permissions were discarded." }
    }

    private func commit(_ value: TogetherSyncState, refresh: Bool = true) throws {
        guard app.dataGeneration == generation else { throw CancellationError() }
        try app.togetherStore.save(value)
        let changed = state?.pair != value.pair || state?.pinnedFingerprint != value.pinnedFingerprint ||
            state?.pendingDisconnect != value.pendingDisconnect || state?.envelopes != value.envelopes
        state = value
        if refresh && changed { refreshActivity() }
    }

    private func deviceKey(_ account: String, create: Bool) throws -> P256.KeyAgreement.PrivateKey {
        let keyName = keyPrefix + account
        if let raw = try TogetherKeychain.read(keyName) { return try P256.KeyAgreement.PrivateKey(rawRepresentation: raw) }
        guard create else { throw TogetherCrypto.Failure.invalidKey }
        let key = P256.KeyAgreement.PrivateKey()
        try TogetherKeychain.write(key.rawRepresentation, as: keyName)
        return key
    }

    private func refreshActivity() {
        guard let current = state, current.canRelay, let pair = current.pair,
              let peer = pair.peerId, let account = session?.accountId, let pin = current.pinnedFingerprint,
              let key = try? deviceKey(account, create: false) else {
            activity = TogetherActivity(events: [], participants: [], today: today)
            return
        }
        let events = (try? TogetherCrypto.openEvents(current.envelopes, pair: pair, account: account, pin: pin, key: key)) ?? []
        activity = TogetherActivity(events: events, participants: [pair.ownerId, peer], today: today)
    }

    private func perform(_ action: () async throws -> Void) async {
        guard !busy, app.dataGeneration == generation else { return }
        busy = true
        notice = nil
        defer { busy = false }
        do {
            try await action()
        } catch let error as TogetherHTTP.Failure {
            switch error.status {
            case 401:
                try? TogetherKeychain.remove(keyPrefix + "session")
                session = nil
                refreshActivity()
                notice = "Sign in again to continue."
            case 403 where error.code == "device_enrollment_required":
                notice = "Enter the private setup code to register this iPhone."
            case 404, 410:
                try? updatePair(nil)
                notice = "This pairing is no longer available."
            case 409:
                notice = "The pairing changed or the invitation expired. Refresh and try again."
            case 429:
                notice = "Too many requests. Wait a minute and try again."
            case 503:
                notice = "Together is currently unavailable. Your personal features still work."
            default:
                notice = "Together could not complete that request."
            }
        } catch is URLError {
            notice = "Couldn’t reach Together. Saved pending changes will retry when you refresh."
        } catch {
            notice = "Together could not read or save its protected state. Check that your phone is unlocked and try again."
        }
    }
}
