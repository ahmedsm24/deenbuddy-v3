import Foundation

/// Tabs in the main tab bar, in display order.
public enum AppTab: String, CaseIterable, Hashable, Sendable, Identifiable {
    case home, quran, aiCompanion, together, more

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home: "Home"
        case .quran: "Quran"
        case .together: "Together"
        case .aiCompanion: "AI Companion"
        case .more: "More"
        }
    }

    public var systemImage: String {
        switch self {
        case .home: "house.fill"
        case .quran: "book.fill"
        case .together: "person.2.fill"
        case .aiCompanion: "bubble.left.fill"
        case .more: "ellipsis"
        }
    }
}

public enum FeatureStatus: Hashable, Sendable {
    case available
    /// Planned for a later checkpoint. The screen explains what is coming and how
    /// its data will be handled, without pretending the feature works.
    case upcoming(summary: String, privacyNote: String)
}

/// Every feature reachable from Home and the All Features menu.
public enum Feature: String, CaseIterable, Hashable, Sendable, Identifiable {
    case prayer
    case quran
    case duas
    case dhikr
    case qibla
    case aiCompanion
    case forYou
    case moments
    case journal
    case silversCorner
    case together

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .prayer: "Prayer"
        case .quran: "Quran"
        case .duas: "Duas"
        case .dhikr: "Dhikr"
        case .qibla: "Qibla"
        case .aiCompanion: "AI Companion"
        case .forYou: "For You"
        case .moments: "Moments"
        case .journal: "Journal"
        case .silversCorner: "Silver's Corner"
        case .together: "Together"
        }
    }

    public var systemImage: String {
        switch self {
        case .prayer: "moon.stars.fill"
        case .quran: "book.fill"
        case .duas: "hands.sparkles.fill"
        case .dhikr: "circle.dotted"
        case .qibla: "location.north.circle"
        case .aiCompanion: "sparkles"
        case .forYou: "envelope.open.fill"
        case .moments: "sparkles"
        case .journal: "book.closed.fill"
        case .silversCorner: "pawprint.fill"
        case .together: "person.2.fill"
        }
    }

    /// The tab that hosts this feature, if it has one.
    public var tab: AppTab? {
        switch self {
        case .quran: .quran
        case .together: .together
        case .aiCompanion: .aiCompanion
        case .prayer, .duas, .dhikr, .qibla, .moments, .forYou, .journal, .silversCorner: nil
        }
    }

    public var artwork: ArtworkSlot? {
        switch self {
        case .prayer: .prayerHeader
        case .quran: .quranHeader
        case .duas: .duasHeader
        case .forYou, .moments: .messagesHeader
        case .silversCorner: .silversCornerHeader
        case .together: .togetherHero
        case .aiCompanion: .birthdayHero
        case .dhikr, .qibla, .journal: nil
        }
    }

    public var isAvailable: Bool {
        status == .available
    }

    public var upcomingSummary: String? {
        if case let .upcoming(summary, _) = status { summary } else { nil }
    }

    public var privacyNote: String? {
        if case let .upcoming(_, note) = status { note } else { nil }
    }

    public var status: FeatureStatus {
        switch self {
        case .together, .quran, .dhikr, .journal, .moments, .prayer, .qibla, .duas, .silversCorner, .aiCompanion, .forYou:
            return .available

        }
    }
}
