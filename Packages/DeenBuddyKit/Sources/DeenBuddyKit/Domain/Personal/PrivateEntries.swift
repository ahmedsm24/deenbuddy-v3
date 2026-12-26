// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Personal/PrivateEntries.swift
import Foundation

public enum PrivateEntryKind: String, Codable, Sendable {
    case journal
    case moment
    case silver
}

public struct PrivateEntry: Identifiable, Codable, Equatable, Sendable {
    public enum ValidationError: Error { case empty, tooLong }
    public let id: UUID
    public let kind: PrivateEntryKind
    public private(set) var title: String
    public private(set) var body: String
    public let createdAt: Date
    public private(set) var modifiedAt: Date

    public init(kind: PrivateEntryKind, title: String, body: String, now: Date) throws {
        id = UUID()
        self.kind = kind
        self.title = ""
        self.body = ""
        createdAt = now
        modifiedAt = now
        try revise(title: title, body: body, now: now)
    }

    public mutating func revise(title: String, body: String, now: Date) throws {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let body = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty || !body.isEmpty else { throw ValidationError.empty }
        guard title.count <= 120, body.count <= 20_000 else { throw ValidationError.tooLong }
        self.title = title
        self.body = body
        modifiedAt = now
    }
}

public struct PrivateEntries: PrivateRecord, Equatable {
    public static let recordKey = "reflections.entries"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.journal, DataCategoryCatalog.reflections]
    public private(set) var entries: [PrivateEntry]

    public init(entries: [PrivateEntry] = []) {
        self.entries = entries
    }

    public func entries(of kind: PrivateEntryKind) -> [PrivateEntry] {
        entries.filter { $0.kind == kind }.sorted {
            if $0.modifiedAt == $1.modifiedAt { return $0.id.uuidString < $1.id.uuidString }
            return $0.modifiedAt > $1.modifiedAt
        }
    }

    public mutating func save(_ entry: PrivateEntry) {
        if let index = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[index] = entry
        } else {
            entries.append(entry)
        }
    }

    public mutating func remove(_ id: UUID) {
        entries.removeAll { $0.id == id }
    }
}
