// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Together/TogetherCrypto.swift
#if canImport(CryptoKit)
import CryptoKit
import Foundation

public enum TogetherCrypto {
    public enum Failure: Error { case invalidKey, invalidEvent }

    public static func base64url(_ bytes: Data) -> String {
        bytes.base64EncodedString().replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }

    public static func decode(_ value: String) throws -> Data {
        let pad = (4 - value.count % 4) % 4
        guard let data = Data(base64Encoded: value.replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/") + String(repeating: "=", count: pad)),
              base64url(data) == value else { throw Failure.invalidKey }
        return data
    }

    public static func fingerprint(_ pair: TogetherPair, account: String, key: P256.KeyAgreement.PrivateKey) throws -> String {
        guard let peer = pair.peerId, let a = pair.ownerKey, let b = pair.peerKey,
              TogetherAction.isCanonicalID(pair.id), pair.includes(account), pair.ownerId != peer,
              base64url(key.publicKey.x963Representation) == (account == pair.ownerId ? a : b) else { throw Failure.invalidKey }
        let other = account == pair.ownerId ? b : a
        _ = try P256.KeyAgreement.PublicKey(x963Representation: decode(other))
        let value = try JSONSerialization.data(withJSONObject: ["deenbuddy-peer-v1", pair.id, pair.ownerId, peer, a, b])
        return base64url(Data(SHA256.hash(data: value)))
    }

    public static func seal(_ action: TogetherAction, pair: TogetherPair, account: String, pin: String,
                     key: P256.KeyAgreement.PrivateKey) throws -> TogetherUpload {
        guard action.isValid, pair.effectiveConsent.contains(action.category) else { throw Failure.invalidEvent }
        let id = UUID().uuidString.lowercased()
        let secret = try directionalKey(pair, account: account, author: account, pin: pin, key: key)
        let context = try aad(pair.id, author: account, category: action.category, id: id, revision: pair.revision, anchor: action.isAnchor)
        let bytes = try JSONEncoder().encode(action)
        guard let sealed = try AES.GCM.seal(bytes, using: secret, authenticating: context).combined else { throw Failure.invalidEvent }
        return TogetherUpload(eventId: id, category: action.category, revision: pair.revision, sealed: base64url(sealed), anchor: action.isAnchor)
    }

    public static func openEvents(_ envelopes: [TogetherEnvelope], pair: TogetherPair, account: String, pin: String,
                           key: P256.KeyAgreement.PrivateKey) throws -> [TogetherActivity.Event] {
        guard let peer = pair.peerId else { throw Failure.invalidKey }
        let keys = [
            pair.ownerId: try directionalKey(pair, account: account, author: pair.ownerId, pin: pin, key: key),
            peer: try directionalKey(pair, account: account, author: peer, pin: pin, key: key)
        ]
        return envelopes.compactMap { envelope in
            guard let secret = keys[envelope.authorId] else { return nil }
            return try? open(envelope, pair: pair, secret: secret)
        }
    }

    private static func open(_ envelope: TogetherEnvelope, pair: TogetherPair, secret: SymmetricKey) throws -> TogetherActivity.Event {
        guard TogetherAction.isCanonicalID(envelope.eventId),
              pair.effectiveConsent.contains(envelope.category) else { throw Failure.invalidEvent }
        let context = try aad(pair.id, author: envelope.authorId, category: envelope.category,
                              id: envelope.eventId, revision: envelope.revision, anchor: envelope.anchor)
        let box = try AES.GCM.SealedBox(combined: decode(envelope.sealed))
        let bytes = try AES.GCM.open(box, using: secret, authenticating: context)
        let action = try JSONDecoder().decode(TogetherAction.self, from: bytes)
        guard action.isValid, action.category == envelope.category, action.isAnchor == envelope.anchor else {
            throw Failure.invalidEvent
        }
        return .init(id: envelope.eventId, authorId: envelope.authorId, action: action)
    }

    private static func directionalKey(_ pair: TogetherPair, account: String, author: String, pin: String,
                                       key: P256.KeyAgreement.PrivateKey) throws -> SymmetricKey {
        guard try fingerprint(pair, account: account, key: key) == pin,
              pair.fingerprint == pin, let remote = account == pair.ownerId ? pair.peerKey : pair.ownerKey else {
            throw Failure.invalidKey
        }
        let peer = try P256.KeyAgreement.PublicKey(x963Representation: decode(remote))
        let shared = try key.sharedSecretFromKeyAgreement(with: peer)
        let info = try JSONSerialization.data(withJSONObject: ["deenbuddy-author-v1", pair.id, author])
        return shared.hkdfDerivedSymmetricKey(using: SHA256.self, salt: Data(SHA256.hash(data: Data(pin.utf8))),
                                              sharedInfo: info, outputByteCount: 32)
    }

    private static func aad(_ pair: String, author: String, category: TogetherCategory, id: String, revision: Int, anchor: Bool) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["deenbuddy-event-v1", pair, author, category.rawValue, id, revision, anchor])
    }
}

#endif
