// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Personal/QuranListening.swift
import Foundation

public enum QuranReciter: String, Codable, CaseIterable, Identifiable, Sendable {
    case husary, minshawi, imported

    public var id: Self { self }
    public var title: String {
        switch self {
        case .husary: "Mahmoud Khalil Al-Husary"
        case .minshawi: "Mohammed Siddiq Al-Minshawi"
        case .imported: "Imported MP3s"
        }
    }

    public func recording(for id: QuranVerseID, in surah: QuranSurah) -> URL? {
        guard self != .imported, id.surah == surah.id, (1...114).contains(id.surah), (1...surah.verseCount).contains(id.verse) else { return nil }
        let folder = self == .husary ? "Husary_128kbps" : "Minshawy_Murattal_128kbps"
        let filename = String(format: "%03d%03d.mp3", id.surah, id.verse)
        var components = URLComponents()
        components.scheme = "https"
        components.host = "everyayah.com"
        components.path = "/data/\(folder)/\(filename)"
        return components.url
    }
}

public struct QuranListening: PrivateRecord, Equatable {
    public static let recordKey = "listening.quran"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.privateHabits]

    public enum Scope: String, Codable, Sendable { case verse, surah }
    public static let speeds: [Double] = [0.75, 1, 1.25]
    public var reciter: QuranReciter = .husary
    public var verse: QuranVerseID?
    public var seconds: Double = 0
    public var speed: Double = 1
    public var scope: Scope = .surah

    public init() {}

    public mutating func select(_ reciter: QuranReciter) {
        guard self.reciter != reciter else { return }
        self.reciter = reciter
        if reciter == .imported, let verse {
            move(to: verse, scope: .surah)
        }
        seconds = 0 // Recording lengths vary by reciter.
    }

    public mutating func move(to verse: QuranVerseID, scope: Scope) {
        self.verse = reciter == .imported ? QuranVerseID(surah: verse.surah, verse: 1) : verse
        self.scope = reciter == .imported ? .surah : scope
        seconds = 0
    }
}

/// A fixed filename per surah keeps imported audio independent of user filenames.
public enum QuranImport {
    public static let directoryName = "QuranAudio"
    public static let maximumFileBytes = 100 * 1024 * 1024

    public static func fileURL(for surah: Int, in privateDirectory: URL) -> URL? {
        guard (1...114).contains(surah) else { return nil }
        return privateDirectory.appendingPathComponent(directoryName, isDirectory: true)
            .appendingPathComponent("\(surah).mp3", isDirectory: false)
    }

    public static func isImportedAudio(path: String) -> Bool {
        let components = path.split(separator: "/", omittingEmptySubsequences: false)
        guard components.count == 3, components[0] == Substring(DataDomainKind.private.directoryName),
              components[1] == Substring(directoryName), components[2].hasSuffix(".mp3"),
              let surah = Int(components[2].dropLast(4)), (1...114).contains(surah) else { return false }
        return components[2] == "\(surah).mp3"
    }
}
