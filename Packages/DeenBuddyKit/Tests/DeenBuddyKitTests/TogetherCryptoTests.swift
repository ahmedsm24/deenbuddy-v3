// Packages/DeenBuddyKit/Tests/DeenBuddyKitTests/TogetherCryptoTests.swift
#if canImport(CryptoKit)
import CryptoKit
import Foundation
import XCTest
import DeenBuddyKit

final class TogetherCryptoTests: XCTestCase {
    private struct Fixture: Decodable {
        let pair: TogetherPair
        let event: TogetherEnvelope
    }

    func testNodeWireVectorAndDeviceRoundTrip() throws {
        let fixture = try JSONDecoder().decode(Fixture.self, from: Data(Self.vector.utf8))
        let pair = fixture.pair
        let peer = try XCTUnwrap(pair.peerId)
        let pin = try XCTUnwrap(pair.fingerprint)
        let ownerKey = try P256.KeyAgreement.PrivateKey(rawRepresentation: Data(repeating: 0, count: 31) + Data([1]))
        let peerKey = try P256.KeyAgreement.PrivateKey(rawRepresentation: Data(repeating: 0, count: 31) + Data([2]))
        XCTAssertEqual(try TogetherCrypto.fingerprint(pair, account: peer, key: peerKey), pin)
        XCTAssertEqual(try TogetherCrypto.openEvents([fixture.event], pair: pair, account: peer, pin: pin, key: peerKey).first?.action,
                       .encouragement(.keepGoing))

        let upload = try TogetherCrypto.seal(.encouragement(.thinkingOfYou), pair: pair, account: pair.ownerId, pin: pin, key: ownerKey)
        let event = TogetherEnvelope(cursor: 2, eventId: upload.eventId, authorId: pair.ownerId,
                                     category: upload.category, revision: upload.revision, sealed: upload.sealed, anchor: upload.anchor)
        XCTAssertEqual(try TogetherCrypto.openEvents([event], pair: pair, account: peer, pin: pin, key: peerKey).first?.action,
                       .encouragement(.thinkingOfYou))
        let relabelled = TogetherEnvelope(cursor: 2, eventId: upload.eventId, authorId: peer,
                                         category: upload.category, revision: upload.revision, sealed: upload.sealed, anchor: upload.anchor)
        XCTAssertTrue(try TogetherCrypto.openEvents([relabelled], pair: pair, account: peer, pin: pin, key: peerKey).isEmpty)
        XCTAssertThrowsError(try TogetherCrypto.openEvents([event], pair: pair, account: peer, pin: "untrusted", key: peerKey))
    }

    // Synthetic P-256 scalars 1 and 2. Node/OpenSSL produced the combined ciphertext.
    private static let vector = #"{"pair":{"id":"00000000-0000-4000-8000-000000000003","state":"active","revision":6,"ownerId":"00000000-0000-4000-8000-000000000001","peerId":"00000000-0000-4000-8000-000000000002","ownerKey":"BGsX0fLhLEJH-Lzm5WOkQPJ3A32BLeszoPShOUXYmMKWT-NC4v4af5uO5-tKfA-eFivOM1drMV7Oy7ZAaDe_UfU","peerKey":"BHzyexiNA09-ilI4AwS1GsPAiWnid_IbNaYLSPxHZpl4B3dVENuO0EApPZrGn3Qw27p9reY86YIpngS3nSJ4c9E","fingerprint":"fbJbF5hokL9n5LBSE3lqi21GgfnV8OUP5VYkfSTYnyU","verified":true,"myConsent":["encouragement"],"effectiveConsent":["encouragement"]},"event":{"cursor":1,"eventId":"00000000-0000-4000-8000-000000000004","authorId":"00000000-0000-4000-8000-000000000001","category":"encouragement","revision":6,"sealed":"AAECAwQFBgcICQoL21bN9nPdN9RlQTNBZ-NYxMVNuiXF2DpIzJYP4RGIobkHov_fyLZIEiIGK-zSHAA5pFv8jg","anchor":false}}"#
}
#endif
