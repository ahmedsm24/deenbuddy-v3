// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Personal/DuaLibrary.swift
import Foundation

public enum DuaCategory: String, CaseIterable, Identifiable, Sendable {
    case guidance = "Guidance and ease"
    case mercy = "Mercy and forgiveness"
    case family = "Family and community"
    case hardship = "Hardship and provision"

    public var id: String { rawValue }
}

public struct QuranicDua: Identifiable, Sendable {
    public let title: String
    public let category: DuaCategory
    public let surah: Int
    public let range: ClosedRange<Int>

    public var id: String { "\(surah):\(range.lowerBound)" }
    public var reference: String {
        range.lowerBound == range.upperBound ? "Quran \(id)" : "Quran \(id)–\(range.upperBound)"
    }

    public static let entries: [QuranicDua] = [
        .init(title: "Steadfast guidance", category: .guidance, surah: 3, range: 8...8),
        .init(title: "Ease in a difficult task", category: .guidance, surah: 20, range: 25...28),
        .init(title: "Good in this life and the next", category: .guidance, surah: 2, range: 201...201),
        .init(title: "Pardon and mercy", category: .mercy, surah: 2, range: 286...286),
        .init(title: "Turning back to Allah", category: .mercy, surah: 7, range: 23...23),
        .init(title: "Asking for forgiveness and mercy", category: .mercy, surah: 23, range: 118...118),
        .init(title: "Prayer for parents and believers", category: .family, surah: 14, range: 41...41),
        .init(title: "Comfort in family", category: .family, surah: 25, range: 74...74),
        .init(title: "Mercy for fellow believers", category: .family, surah: 59, range: 10...10),
        .init(title: "The supplication of Yunus", category: .hardship, surah: 21, range: 87...87),
        .init(title: "Asking for provision", category: .hardship, surah: 28, range: 24...24),
        .init(title: "Asking for patience", category: .hardship, surah: 2, range: 250...250),
    ]

    public func verses(in corpus: QuranCorpus) -> [QuranVerse] {
        guard let chapter = corpus.surahs.first(where: { $0.id == surah }) else { return [] }
        return corpus.verses(in: chapter).filter { range.contains($0.id.verse) }
    }
}

public struct DuaFavorites: PrivateRecord, Equatable {
    public static let recordKey = "favorites.duas"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.favorites]
    public var ids: Set<String> = []

    public init() {}

    public mutating func toggle(_ id: String) {
        if !ids.insert(id).inserted { ids.remove(id) }
    }
}
