import Foundation

/// The only serializer for data intended to leave the device.
///
/// Partner synchronization (Checkpoint 3) must send bytes produced here. The
/// generic constraint means a `PrivateRecord` cannot be passed in at compile time;
/// the category check also rejects a shared record that declares private data.
public enum SharedOutbound {
    public enum Failure: Error, Equatable, Sendable {
        case containsPrivateCategory(String)
    }

    public static func encode<Record: SharedRecord>(_ record: Record, preparedAt: Date = Date()) throws -> Data {
        if let category = Record.dataCategories.first(where: { $0.domain != .shared }) {
            throw Failure.containsPrivateCategory(category.id)
        }
        return try RecordCoding.encodeEnvelope(record, savedAt: preparedAt)
    }
}
