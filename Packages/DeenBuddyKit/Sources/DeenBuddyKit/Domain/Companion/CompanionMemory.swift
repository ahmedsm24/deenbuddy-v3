// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Companion/CompanionMemory.swift
import Foundation

public struct CompanionMemory: PrivateRecord, Equatable {
    public static let recordKey = "companion.memory"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.aiConversations]

    public enum Category: String, Codable, CaseIterable, Identifiable, Sendable {
        case name, tone, interest, silver, wellbeing, avoid, other
        public var id: Self { self }
        public var title: String {
            switch self {
            case .name: "Preferred name"
            case .tone: "Conversation tone"
            case .interest: "Interest"
            case .silver: "About Silver"
            case .wellbeing: "Silver wellbeing update"
            case .avoid: "Topic to avoid"
            case .other: "Personal fact"
            }
        }
    }

    public struct Entry: Codable, Equatable, Identifiable, Sendable {
        public let id: UUID
        public let category: Category
        public let text: String
        public let date: Date

        public init?(id: UUID = UUID(), category: Category, text: String, date: Date = Date()) {
            let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard (1...140).contains(clean.count) else { return nil }
            self.id = id
            self.category = category
            self.text = clean
            self.date = date
        }
    }

    public var enabled = false
    public private(set) var entries: [Entry] = []
    public init() {}

    @discardableResult
    public mutating func approve(_ entry: Entry) -> Bool {
        if let existing = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[existing] = entry
        } else {
            if entry.category == .name || entry.category == .tone {
                entries.removeAll { $0.category == entry.category }
            }
            guard entries.count < 30 else { return false }
            entries.append(entry)
        }
        return true
    }

    public mutating func remove(_ id: UUID) { entries.removeAll { $0.id == id } }

    public func context(for message: String, intent: CompanionIntent, now: Date = Date()) -> [String] {
        guard enabled else { return [] }
        let messageWords = Self.words(message)
        let silverMentioned = messageWords.contains("silver")
        return Array(entries.reversed().compactMap { entry -> String? in
            switch entry.category {
            case .name:
                guard intent == .greeting || messageWords.contains("name") else { return nil }
            case .tone: break
            case .silver:
                guard silverMentioned else { return nil }
            case .wellbeing:
                let age = now.timeIntervalSince(entry.date)
                guard silverMentioned, age >= 0, age < 48 * 60 * 60 else { return nil }
                let date = entry.date.ISO8601Format().prefix(10)
                return "Past observation on \(date), which may have changed: \(entry.text)"
            case .avoid, .interest, .other:
                guard !messageWords.isDisjoint(with: Self.words(entry.text)) else { return nil }
            }
            return "\(entry.category.title): \(entry.text)"
        }.prefix(3))
    }

    private static func words(_ text: String) -> Set<String> {
        let common: Set<String> = ["that", "about", "this", "what", "with", "have", "would", "like", "some", "your", "want", "been"]
        return Set(text.lowercased().split { !$0.isLetter }.map(String.init)
            .filter { $0.count > 3 && !common.contains($0) })
    }
}
