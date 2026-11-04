import Foundation

/// A value that can be persisted by a `DomainStore`.
///
/// Every record belongs to exactly one data domain through its `Domain` associated
/// type, so a record type cannot be stored in, or serialized for, the other domain.
public protocol DomainRecord: Codable, Sendable {
    associatedtype Domain: DataDomain

    /// Stable storage key, also used as the file name. Lowercase ASCII letters,
    /// digits, dots, and hyphens only.
    static var recordKey: String { get }

    /// Version of the encoded shape. Increase it when the shape changes incompatibly.
    static var schemaVersion: Int { get }

    /// User-facing data categories this record holds. Every category must belong
    /// to the record's domain; `DomainStore` refuses records that violate this.
    static var dataCategories: [DataCategory] { get }
}

/// Domain A records: local only, never partner-synchronized.
public protocol PrivateRecord: DomainRecord where Domain == PrivateDomain {}

/// Domain B records: only explicitly authorized shared information.
public protocol SharedRecord: DomainRecord where Domain == SharedDomain {}

public enum RecordKeyValidator {
    public static func isValid(_ key: String) -> Bool {
        guard !key.isEmpty, key.count <= 64, key.first != ".", key.last != "." else {
            return false
        }
        return key.unicodeScalars.allSatisfy { scalar in
            switch scalar {
            case "a"..."z", "0"..."9", ".", "-": true
            default: false
            }
        }
    }
}
