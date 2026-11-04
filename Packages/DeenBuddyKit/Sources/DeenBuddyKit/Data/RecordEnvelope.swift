import Foundation

/// On-disk wrapper around every persisted record.
///
/// The header lets the store reject files that were moved between domains,
/// renamed, or written by a newer schema before the payload is decoded.
struct RecordEnvelope<Payload: Codable>: Codable {
    static var format: String { "deenbuddy.record" }

    let format: String
    let domain: DataDomainKind
    let recordKey: String
    let schemaVersion: Int
    let savedAt: Date
    let payload: Payload
}

struct RecordEnvelopeHeader: Decodable {
    let format: String
    let domain: DataDomainKind
    let recordKey: String
    let schemaVersion: Int
}

enum RecordCoding {
    static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    static func encodeEnvelope<Record: DomainRecord>(_ record: Record, savedAt: Date) throws -> Data {
        let envelope = RecordEnvelope(
            format: RecordEnvelope<Record>.format,
            domain: Record.Domain.kind,
            recordKey: Record.recordKey,
            schemaVersion: Record.schemaVersion,
            savedAt: savedAt,
            payload: record
        )
        return try makeEncoder().encode(envelope)
    }
}
