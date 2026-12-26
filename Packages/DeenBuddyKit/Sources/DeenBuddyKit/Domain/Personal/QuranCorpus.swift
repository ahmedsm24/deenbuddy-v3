// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Personal/QuranCorpus.swift
import Foundation

public struct QuranSurah: Decodable, Identifiable, Sendable {
    public let id: Int
    public let title: String
    public let arabic: String
    public let meaning: String
    public let verseCount: Int
}

public struct QuranVerseID: Codable, Hashable, Sendable {
    public let surah: Int
    public let verse: Int

    public init(surah: Int, verse: Int) {
        self.surah = surah
        self.verse = verse
    }
}

public struct QuranVerse: Identifiable, Sendable {
    public let id: QuranVerseID
    public let arabic: String
    public let translation: String
}

public struct QuranCorpus: Sendable {
    public enum LoadError: Error { case missingResource, invalidCorpus }

    public let surahs: [QuranSurah]
    private let verses: [QuranVerseID: QuranVerse]

    public func verse(_ id: QuranVerseID) -> QuranVerse? { verses[id] }

    public func verses(in surah: QuranSurah) -> [QuranVerse] {
        guard surahs.contains(where: { $0.id == surah.id && $0.verseCount == surah.verseCount }) else { return [] }
        return (1...surah.verseCount).compactMap { verses[QuranVerseID(surah: surah.id, verse: $0)] }
    }

    public static func bundled() throws -> QuranCorpus {
        let metadata = try resource("surahs", "json")
        let surahs = try JSONDecoder().decode([QuranSurah].self, from: Data(contentsOf: metadata))
        guard surahs.map(\.id) == Array(1...114),
              surahs.allSatisfy({ (1...286).contains($0.verseCount) }),
              surahs.reduce(0, { $0 + $1.verseCount }) == 6236 else { throw LoadError.invalidCorpus }

        let arabic = try parse(String(contentsOf: resource("tanzil-uthmani", "txt"), encoding: .utf8))
        let english = try parse(String(contentsOf: resource("en.pickthall", "txt"), encoding: .utf8))
        guard arabic.count == 6236, english.count == 6236 else { throw LoadError.invalidCorpus }

        var verses: [QuranVerseID: QuranVerse] = [:]
        for surah in surahs {
            for number in 1...surah.verseCount {
                let id = QuranVerseID(surah: surah.id, verse: number)
                guard let original = arabic[id], let translation = english[id] else { throw LoadError.invalidCorpus }
                verses[id] = QuranVerse(id: id, arabic: original, translation: translation)
            }
        }
        return QuranCorpus(surahs: surahs, verses: verses)
    }

    private static func resource(_ name: String, _ ext: String) throws -> URL {
        guard let url = Bundle.module.url(forResource: name, withExtension: ext, subdirectory: "Quran") else {
            throw LoadError.missingResource
        }
        return url
    }

    private static func parse(_ source: String) throws -> [QuranVerseID: String] {
        var verses: [QuranVerseID: String] = [:]
        for line in source.split(whereSeparator: \.isNewline) {
            if line.first == "#" || line.allSatisfy(\.isWhitespace) { continue }
            let fields = line.split(separator: "|", maxSplits: 2, omittingEmptySubsequences: false)
            guard fields.count == 3, let surah = Int(fields[0]), let verse = Int(fields[1]),
                  !fields[2].allSatisfy(\.isWhitespace) else { throw LoadError.invalidCorpus }
            let id = QuranVerseID(surah: surah, verse: verse)
            guard verses.updateValue(String(fields[2]), forKey: id) == nil else { throw LoadError.invalidCorpus }
        }
        return verses
    }
}

public struct QuranReading: PrivateRecord, Equatable {
    public static let recordKey = "reading.quran"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.privateHabits, DataCategoryCatalog.favorites]

    public var bookmarks: Set<QuranVerseID>
    public var lastRead: QuranVerseID?
    public var lastReadAt: Date?

    public init(bookmarks: Set<QuranVerseID> = [], lastRead: QuranVerseID? = nil) {
        self.bookmarks = bookmarks
        self.lastRead = lastRead
    }

    public mutating func markRead(_ verse: QuranVerseID, at timestamp: Date = Date()) {
        lastRead = verse
        lastReadAt = timestamp
    }

    public mutating func toggleBookmark(_ id: QuranVerseID) {
        if !bookmarks.insert(id).inserted { bookmarks.remove(id) }
    }
}
