import Foundation

/// A user-facing category of application-managed data and the domain it lives in.
public struct DataCategory: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let domain: DataDomainKind

    public init(id: String, title: String, domain: DataDomainKind) {
        self.id = id
        self.title = title
        self.domain = domain
    }
}

/// The section 8 inventory of private (Domain A) and shared (Domain B) data,
/// plus the excused-day and pause categories from approved decision 3.
///
/// The Together screen renders these lists, and every `DomainRecord` declares
/// which of these categories it holds, so the UI and the persistence layer use
/// the same classification.
public enum DataCategoryCatalog {
    // Domain A: private.
    public static let journal = DataCategory(id: "journal", title: "Journal", domain: .private)
    public static let aiConversations = DataCategory(id: "ai-conversations", title: "AI conversations", domain: .private)
    public static let prayerTracking = DataCategory(id: "prayer-tracking", title: "Prayer tracking", domain: .private)
    public static let excusedDays = DataCategory(id: "excused-days", title: "Excused days and your reasons for any pause", domain: .private)
    public static let privateHabits = DataCategory(id: "private-habits", title: "Personal habits", domain: .private)
    public static let personalNotes = DataCategory(id: "personal-notes", title: "Personal notes", domain: .private)
    public static let reflections = DataCategory(id: "reflections", title: "Reflections", domain: .private)
    public static let personalPreferences = DataCategory(id: "personal-preferences", title: "Preferences, including your name", domain: .private)
    public static let favorites = DataCategory(id: "favorites", title: "Favorites", domain: .private)

    // Domain B: shared, only when both participants authorize it.
    public static let sharedHabitDefinitions = DataCategory(id: "shared-habit-definitions", title: "Shared habits you both accepted", domain: .shared)
    public static let completionEvents = DataCategory(id: "completion-events", title: "Check-ins for those shared habits", domain: .shared)
    public static let pausedDays = DataCategory(id: "paused-days", title: "Days a shared habit is paused, never why", domain: .shared)
    public static let sharedChallenges = DataCategory(id: "shared-challenges", title: "Shared challenges", domain: .shared)
    public static let sharedStreaks = DataCategory(id: "shared-streaks", title: "Shared streaks", domain: .shared)
    public static let encouragement = DataCategory(id: "encouragement", title: "Encouragement you send each other", domain: .shared)
    public static let connectionMetadata = DataCategory(id: "connection-metadata", title: "Connection details", domain: .shared)

    public static let privateCategories: [DataCategory] = [
        journal, aiConversations, prayerTracking, excusedDays, privateHabits,
        personalNotes, reflections, personalPreferences, favorites,
    ]

    public static let sharedCategories: [DataCategory] = [
        sharedHabitDefinitions, completionEvents, pausedDays, sharedChallenges,
        sharedStreaks, encouragement, connectionMetadata,
    ]

    public static var all: [DataCategory] { privateCategories + sharedCategories }
}
