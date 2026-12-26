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
        entry(AppTourRecord.self),
        entry(ExperiencePreference.self),
        entry(ThemePreference.self),
        entry(QuranReading.self),
        entry(DhikrProgress.self),
        entry(PrivateEntries.self),
        entry(CompanionConversation.self),
        entry(CompanionMemory.self),
        entry(QuranListening.self),
        entry(PrayerPreference.self),
        entry(PrayerHistory.self),
        entry(DuaFavorites.self),
        entry(ReminderPreference.self),
        entry(PrayerReminderPreference.self),
        entry(ExcusalLog.self),
        entry(TogetherLedger.self),
        entry(TogetherSyncState.self),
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
    public var isImportedQuranAudio: Bool { QuranImport.isImportedAudio(path: relativePath) }
}

public struct DataInventory: Sendable {
    /// Sorted by path.
    public let files: [StoredFile]

    public var isEmpty: Bool { files.isEmpty }
    public var unrecognizedFiles: [StoredFile] { files.filter { $0.record == nil && !$0.isImportedQuranAudio } }
}

public enum DataControlError: Error, Equatable, Sendable {
    case unreadable(path: String, reason: String)
    case exportFailed(reason: String)
}

extension LocalDataStack {
    public static let exportFormat = "deenbuddy.export"

    /// Every file under the data root, including files Deen Buddy does not
    /// recognize, so nothing stored is hidden.
    public func inventory() throws -> DataInventory {
        var files: [StoredFile] = []
        let keys: Set<URLResourceKey> = [.isSymbolicLinkKey, .isDirectoryKey, .isRegularFileKey, .fileSizeKey]

        func visit(_ directory: URL, prefix: String) throws {
            let items: [URL]
            do {
                items = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: Array(keys))
            } catch let error as CocoaError where prefix.isEmpty &&
                (error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile) {
                return
            } catch {
                throw DataControlError.unreadable(path: prefix, reason: String(describing: error))
            }

            for item in items {
                let relativePath = prefix.isEmpty ? item.lastPathComponent : "\(prefix)/\(item.lastPathComponent)"
                let values = try item.resourceValues(forKeys: keys)
                if values.isSymbolicLink == true {
                    throw DataControlError.unreadable(path: relativePath, reason: "Symbolic links are outside the managed data inventory.")
                }
                if values.isDirectory == true {
                    try visit(item, prefix: relativePath)
                } else if values.isRegularFile == true {
                    files.append(describe(relativePath: relativePath, byteCount: values.fileSize))
                } else {
                    throw DataControlError.unreadable(path: relativePath, reason: "Unsupported file type.")
                }
            }
        }

        try visit(rootDirectory, prefix: "")
        return DataInventory(files: files.sorted { $0.relativePath < $1.relativePath })
    }

    /// One JSON document holding every file under the data root: each record
    /// exactly as stored. Imported recitations are listed without their audio bytes.
    public func exportDocument(exportedAt: Date) throws -> Data {
        var exported: [[String: Any]] = []
        for file in try inventory().files {
            if file.isImportedQuranAudio {
                exported.append(["path": file.relativePath, "domain": DataDomainKind.private.rawValue,
                                 "media": "Imported Quran audio", "contentIncluded": false])
                continue
            }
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

    /// Keeps the original gift marker in place throughout a user reset.
    /// A failed removal can be retried without exposing the attribution again.
    public func deleteAllData(preservingBirthdayCompletion: Bool = false) throws {
        let fileManager = FileManager.default
        let privateDirectory = privateStore.directory.lastPathComponent
        let marker = privateStore.fileURL(for: BirthdayPresentationRecord.self).lastPathComponent
        do {
            let names = try fileManager.contentsOfDirectory(atPath: rootDirectory.path)
            for name in names.sorted() {
                let item = rootDirectory.appendingPathComponent(name)
                if preservingBirthdayCompletion && name == privateDirectory {
                    for child in try fileManager.contentsOfDirectory(atPath: item.path).sorted() where child != marker {
                        try fileManager.removeItem(at: item.appendingPathComponent(child))
                    }
                } else {
                    try fileManager.removeItem(at: item)
                }
            }
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            // A missing root is already empty. A missing child during removal
            // must still be reported so a caller can retry the whole reset.
            if fileManager.fileExists(atPath: rootDirectory.path) {
                throw DomainStoreError.deleteFailed(recordKey: "*", reason: String(describing: error))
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
        } else if domain == .private, components.count == 3, components[1] == "OnDevice",
                  components[2].hasSuffix(".json") {
            let key = String(components[2].dropLast(".json".count))
            if [CompanionConversation.recordKey, CompanionMemory.recordKey].contains(key) {
                record = RecordRegistry.entry(recordKey: key, domain: .private)
            }
        }
        return StoredFile(relativePath: relativePath, domain: domain, byteCount: byteCount, record: record)
    }

}
