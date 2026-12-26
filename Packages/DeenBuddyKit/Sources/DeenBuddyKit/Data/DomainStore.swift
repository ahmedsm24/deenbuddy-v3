import Foundation

public enum DomainStoreError: Error, Equatable, Sendable {
    case invalidRecordKey(String)
    /// The record declares a data category that belongs to the other domain.
    case categoryDomainMismatch(recordKey: String, category: String)
    /// The file exists but could not be read, for example while iOS Data Protection
    /// keeps it locked. Callers must not treat this as "missing" and overwrite it.
    case unreadable(recordKey: String, reason: String)
    /// The file exists but is not a valid record.
    case corrupted(recordKey: String)
    case domainMismatch(recordKey: String, expected: DataDomainKind, found: DataDomainKind)
    case recordKeyMismatch(expected: String, found: String)
    case unsupportedSchemaVersion(recordKey: String, found: Int, supported: Int)
    case writeFailed(recordKey: String, reason: String)
    case deleteFailed(recordKey: String, reason: String)

    /// True when existing data could not be read, as opposed to a failed save or
    /// delete. The app words its message differently for the two cases.
    public var isReadFailure: Bool {
        switch self {
        case .unreadable, .corrupted, .domainMismatch, .recordKeyMismatch, .unsupportedSchemaVersion:
            true
        case .invalidRecordKey, .categoryDomainMismatch, .writeFailed, .deleteFailed:
            false
        }
    }
}

/// File-backed storage for the records of exactly one data domain.
///
/// Each record is a JSON file named `<recordKey>.json` inside the domain's own
/// directory. Writes are atomic. On iOS each file gets the domain's Data
/// Protection class.
public struct DomainStore<Domain: DataDomain>: Sendable {
    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    public func fileURL<Record: DomainRecord>(for type: Record.Type) -> URL where Record.Domain == Domain {
        recordDirectory(for: type).appendingPathComponent("\(Record.recordKey).json", isDirectory: false)
    }

    private func recordDirectory<Record: DomainRecord>(for type: Record.Type) -> URL where Record.Domain == Domain {
        if Domain.kind == .private, [CompanionConversation.recordKey, CompanionMemory.recordKey].contains(Record.recordKey) {
            return directory.appendingPathComponent("OnDevice", isDirectory: true)
        }
        return directory
    }

    /// Treats an explicit missing-file result as absent. Other read failures
    /// are surfaced so locked or unreadable data is never mistaken for a new install.
    public func load<Record: DomainRecord>(_ type: Record.Type) throws -> Record? where Record.Domain == Domain {
        try validate(type)
        let url = fileURL(for: type)
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return nil
        } catch {
            throw DomainStoreError.unreadable(recordKey: Record.recordKey, reason: String(describing: error))
        }

        let decoder = RecordCoding.makeDecoder()
        let header: RecordEnvelopeHeader
        do {
            header = try decoder.decode(RecordEnvelopeHeader.self, from: data)
        } catch {
            throw DomainStoreError.corrupted(recordKey: Record.recordKey)
        }
        guard header.format == RecordEnvelope<Record>.format else {
            throw DomainStoreError.corrupted(recordKey: Record.recordKey)
        }
        guard header.domain == Domain.kind else {
            throw DomainStoreError.domainMismatch(recordKey: Record.recordKey, expected: Domain.kind, found: header.domain)
        }
        guard header.recordKey == Record.recordKey else {
            throw DomainStoreError.recordKeyMismatch(expected: Record.recordKey, found: header.recordKey)
        }
        guard header.schemaVersion <= Record.schemaVersion else {
            throw DomainStoreError.unsupportedSchemaVersion(
                recordKey: Record.recordKey,
                found: header.schemaVersion,
                supported: Record.schemaVersion
            )
        }

        do {
            return try decoder.decode(RecordEnvelope<Record>.self, from: data).payload
        } catch {
            throw DomainStoreError.corrupted(recordKey: Record.recordKey)
        }
    }

    public func save<Record: DomainRecord>(_ record: Record, savedAt: Date = Date()) throws where Record.Domain == Domain {
        try validate(Record.self)
        let data: Data
        do {
            data = try RecordCoding.encodeEnvelope(record, savedAt: savedAt)
        } catch {
            throw DomainStoreError.writeFailed(recordKey: Record.recordKey, reason: String(describing: error))
        }

        do {
            let parent = recordDirectory(for: Record.self)
            try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
            #if os(iOS)
            if Domain.kind == .private, [CompanionConversation.recordKey, CompanionMemory.recordKey].contains(Record.recordKey) {
                // Fail closed if the directory cannot be protected from backups.
                var values = URLResourceValues()
                values.isExcludedFromBackup = true
                var protectedDirectory = parent
                try protectedDirectory.setResourceValues(values)
            }
            #endif
            try data.write(to: fileURL(for: Record.self), options: Self.writingOptions)
        } catch {
            throw DomainStoreError.writeFailed(recordKey: Record.recordKey, reason: String(describing: error))
        }
    }

    public func delete<Record: DomainRecord>(_ type: Record.Type) throws where Record.Domain == Domain {
        try validate(type)
        let url = fileURL(for: type)
        guard FileManager.default.fileExists(atPath: url.path) else {
            return
        }
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            throw DomainStoreError.deleteFailed(recordKey: Record.recordKey, reason: String(describing: error))
        }
    }

    /// Record keys that currently have a file in this domain's directory.
    public func storedRecordKeys() -> [String] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        return names
            .filter { $0.hasSuffix(".json") }
            .map { String($0.dropLast(".json".count)) }
            .sorted()
    }

    /// Removes every record in this domain and leaves the other domain untouched.
    public func deleteAll() throws {
        guard FileManager.default.fileExists(atPath: directory.path) else {
            return
        }
        do {
            try FileManager.default.removeItem(at: directory)
        } catch {
            throw DomainStoreError.deleteFailed(recordKey: "*", reason: String(describing: error))
        }
    }

    private func validate<Record: DomainRecord>(_ type: Record.Type) throws where Record.Domain == Domain {
        guard RecordKeyValidator.isValid(Record.recordKey) else {
            throw DomainStoreError.invalidRecordKey(Record.recordKey)
        }
        if let misplaced = Record.dataCategories.first(where: { $0.domain != Domain.kind }) {
            throw DomainStoreError.categoryDomainMismatch(recordKey: Record.recordKey, category: misplaced.id)
        }
    }

    private static var writingOptions: Data.WritingOptions {
        var options: Data.WritingOptions = [.atomic]
        #if os(iOS) || os(watchOS) || os(tvOS) || os(visionOS)
        switch Domain.kind.fileProtection {
        case .complete:
            options.insert(.completeFileProtection)
        case .completeUntilFirstUserAuthentication:
            options.insert(.completeFileProtectionUntilFirstUserAuthentication)
        }
        #endif
        return options
    }
}

public extension DomainStore where Domain == PrivateDomain {
    /// Installs a validated staging file into the private data inventory.
    func installQuranAudio(_ staged: URL, for surah: Int) throws {
        guard let destination = QuranImport.fileURL(for: surah, in: directory) else {
            throw CocoaError(.fileWriteInvalidFileName)
        }
        let files = FileManager.default
        let folder = destination.deletingLastPathComponent()
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        #if os(iOS)
        var localFolder = folder
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try localFolder.setResourceValues(values)
        try files.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
                                ofItemAtPath: staged.path)
        #endif
        try files.moveItem(at: staged, to: destination)
    }
}
