import Foundation

/// Tabs in the main tab bar, in display order.
public enum AppTab: String, CaseIterable, Hashable, Sendable, Identifiable {
    case home
    case prayer
    case quran
    case duas
    case together

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home: "Home"
        case .prayer: "Prayer"
        case .quran: "Quran"
        case .duas: "Duas"
        case .together: "Together"
        }
    }

    public var systemImage: String {
        switch self {
        case .home: "house.fill"
        case .prayer: "moon.stars.fill"
        case .quran: "book.fill"
        case .duas: "hands.sparkles.fill"
        case .together: "person.2.fill"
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
        case .prayer: .prayer
        case .quran: .quran
        case .duas: .duas
        case .together: .together
        case .dhikr, .forYou, .moments, .journal, .silversCorner: nil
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
        case .dhikr, .journal: nil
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
        case .together:
            return .available
        case .prayer:
            return .upcoming(
                summary: "Prayer times for your location and calculation method, the Qibla direction, gentle reminders, and a private prayer log where you can mark excused days, all calculated on this iPhone.",
                privacyNote: "Your prayer log, including any excused days and your reasons, stays private and is never shared with a partner."
            )
        case .quran:
            return .upcoming(
                summary: "The complete Quran in Arabic with translation, bookmarks, search, and reading progress, readable offline.",
                privacyNote: "Bookmarks and reading progress stay on this iPhone."
            )
        case .duas:
            return .upcoming(
                summary: "Duas for every part of the day, including morning and evening adhkar, with Arabic, translation, transliteration, and sources.",
                privacyNote: "Your favorites stay on this iPhone."
            )
        case .dhikr:
            return .upcoming(
                summary: "A calm dhikr counter with repetition targets.",
                privacyNote: "Your counts stay on this iPhone."
            )
        case .forYou:
            return .upcoming(
                summary: "Encouragement for sabr, shukr, tawakkul, hope, and the days in between.",
                privacyNote: "What you save stays on this iPhone."
            )
        case .moments:
            return .upcoming(
                summary: "Collections of the messages and reflections that mean the most to you.",
                privacyNote: "Your collections and notes stay on this iPhone."
            )
        case .journal:
            return .upcoming(
                summary: "A private journal, with an optional Face ID lock.",
                privacyNote: "Journal entries are never shared with anyone, including a partner."
            )
        case .silversCorner:
            return .upcoming(
                summary: "A cozy corner for Silver: photos, memories, notes, and care reminders.",
                privacyNote: "Photos and notes stay on this iPhone."
            )
        }
    }
}
