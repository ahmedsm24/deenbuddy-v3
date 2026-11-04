import Foundation

/// The five selectable experiences (section 5; approved decision 1).
///
/// Each is an arrangement of the same features over the same data, not a
/// separate app: an experience owns no records, so choosing one changes only
/// `ExperiencePreference`, and can never erase information or change what is
/// shared.
public enum Experience: String, Codable, CaseIterable, Identifiable, Sendable {
    case sanctuary
    case deenBuddy
    case together
    case focus
    case personalStudio

    public static let `default`: Experience = .deenBuddy

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .sanctuary: "Sanctuary"
        case .deenBuddy: "Deen Buddy"
        case .together: "Together"
        case .focus: "Focus"
        case .personalStudio: "Personal Studio"
        }
    }

    public var summary: String {
        switch self {
        case .sanctuary: "Quiet, minimal, and focused on reflection."
        case .deenBuddy: "Your everyday Islamic companion."
        case .together: "Growing in your deen alongside one partner."
        case .focus: "Distraction-free time for Quran, dhikr, and habits."
        case .personalStudio: "Themes, wallpapers, your name, and other preferences."
        }
    }
}

/// The chosen experience. Choosing arrives in Checkpoint 2; until then the app
/// does not write this record and always uses `Experience.default`.
public struct ExperiencePreference: PrivateRecord, Equatable {
    public static let recordKey = "personalization.experience"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.personalPreferences]

    public var experience: Experience

    public init(experience: Experience = .default) {
        self.experience = experience
    }
}
