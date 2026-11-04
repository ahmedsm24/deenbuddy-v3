import Foundation

/// Every record type Deen Buddy can store, with its domain and data categories.
///
/// Inspection, export, and deletion are built on this list, and
/// `DataControlTests` fails when a record type in the sources is missing from
/// it, so no application-managed data is left out of Hamna's view (approved
/// decision 13).
public enum RecordRegistry {
    public struct Entry: Hashable, Sendable {
        public let typeName: String
        public let recordKey: String
        public let domain: DataDomainKind
        public let categories: [DataCategory]
    }

    public static let entries: [Entry] = [
        entry(NamePreference.self),
        entry(BirthdayPresentationRecord.self),
        entry(ExperiencePreference.self),
        entry(ExcusalLog.self),
        entry(TogetherLedger.self),
    ]

    public static func entry(recordKey: String, domain: DataDomainKind) -> Entry? {
        entries.first { $0.recordKey == recordKey && $0.domain == domain }
    }

    private static func entry<Record: DomainRecord>(_ type: Record.Type) -> Entry {
        Entry(
            typeName: String(describing: type),
            recordKey: Record.recordKey,
            domain: Record.Domain.kind,
            categories: Record.dataCategories
        )
    }
}

/// One file under the data root, described without decoding it.
public struct StoredFile: Hashable, Sendable {
    /// Relative to the data root, for example `Private/personalization.display-name.json`.
    public let relativePath: String
    /// The domain whose directory holds the file; nil for anything outside both.
    public let domain: DataDomainKind?
    public let byteCount: Int?
    /// The registered record type, when the file's name and location match one.
    public let record: RecordRegistry.Entry?
}

public struct DataInventory: Sendable {
    /// Sorted by path.
    public let files: [StoredFile]

    public var isEmpty: Bool { files.isEmpty }
    public var unrecognizedFiles: [StoredFile] { files.filter { $0.record == nil } }
}

public enum DataControlError: Error, Equatable, Sendable {
    case unreadable(path: String, reason: String)
    case exportFailed(reason: String)
}

extension LocalDataStack {
    public static let exportFormat = "deenbuddy.export"

    /// Every file under the data root, including files Deen Buddy does not
    /// recognize, so nothing stored is hidden.
    public func inventory() -> DataInventory {
        let fileManager = FileManager.default
        guard let enumerator = fileManager.enumerator(atPath: rootDirectory.path) else {
            return DataInventory(files: [])
        }
        var files: [StoredFile] = []
        while let relativePath = enumerator.nextObject() as? String {
            let path = rootDirectory.appendingPathComponent(relativePath).path
            var isDirectory: ObjCBool = false
            guard fileManager.fileExists(atPath: path, isDirectory: &isDirectory), !isDirectory.boolValue else {
                continue
            }
            let attributes = try? fileManager.attributesOfItem(atPath: path)
            files.append(describe(relativePath: relativePath, byteCount: attributes.flatMap(Self.byteCount)))
        }
        return DataInventory(files: files.sorted { $0.relativePath < $1.relativePath })
    }

    /// One JSON document holding every file under the data root: each record
    /// exactly as stored, and the Base64 bytes of anything that is not JSON.
    public func exportDocument(exportedAt: Date) throws -> Data {
        var exported: [[String: Any]] = []
        for file in inventory().files {
            let bytes: Data
            do {
                bytes = try Data(contentsOf: rootDirectory.appendingPathComponent(file.relativePath))
            } catch {
                throw DataControlError.unreadable(path: file.relativePath, reason: String(describing: error))
            }
            var entry: [String: Any] = ["path": file.relativePath]
            if let domain = file.domain {
                entry["domain"] = domain.rawValue
            }
            if let record = file.record {
                entry["recordKey"] = record.recordKey
                entry["categories"] = record.categories.map(\.title)
            }
            if let content = try? JSONSerialization.jsonObject(with: bytes, options: [.fragmentsAllowed]) {
                entry["content"] = content
            } else {
                entry["contentBase64"] = bytes.base64EncodedString()
            }
            exported.append(entry)
        }

        let document: [String: Any] = [
            "format": Self.exportFormat,
            "formatVersion": 1,
            "exportedAt": ISO8601DateFormatter().string(from: exportedAt),
            "files": exported,
        ]
        do {
            return try JSONSerialization.data(withJSONObject: document, options: [.prettyPrinted, .sortedKeys])
        } catch {
            throw DataControlError.exportFailed(reason: String(describing: error))
        }
    }

    /// Deletes everything under the data root: both domains and anything else.
    public func deleteAllData() throws {
        let fileManager = FileManager.default
        guard fileManager.fileExists(atPath: rootDirectory.path) else {
            return
        }
        do {
            for name in try fileManager.contentsOfDirectory(atPath: rootDirectory.path) {
                try fileManager.removeItem(at: rootDirectory.appendingPathComponent(name))
            }
        } catch {
            throw DomainStoreError.deleteFailed(recordKey: "*", reason: String(describing: error))
        }
    }

    private func describe(relativePath: String, byteCount: Int?) -> StoredFile {
        let components = relativePath.split(separator: "/").map(String.init)
        let domain = components.count >= 2
            ? DataDomainKind.allCases.first { $0.directoryName == components[0] }
            : nil
        var record: RecordRegistry.Entry?
        if let domain, components.count == 2, components[1].hasSuffix(".json") {
            record = RecordRegistry.entry(recordKey: String(components[1].dropLast(".json".count)), domain: domain)
        }
        return StoredFile(relativePath: relativePath, domain: domain, byteCount: byteCount, record: record)
    }

    private static func byteCount(from attributes: [FileAttributeKey: Any]) -> Int? {
        switch attributes[.size] {
        case let value as Int: value
        case let value as UInt64: Int(exactly: value)
        case let value as NSNumber: value.intValue
        default: nil
        }
    }
}
