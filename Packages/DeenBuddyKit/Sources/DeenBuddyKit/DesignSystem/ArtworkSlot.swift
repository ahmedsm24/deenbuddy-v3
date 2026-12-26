import Foundation

/// Named image sets in `DeenBuddy/Resources/Assets.xcassets/Artwork/`.
///
/// Each slot holds one image from the Deen Buddy artwork pack, kept in full under
/// `Design/ArtworkPack/`. An empty slot draws a gradient placeholder, and
/// replacing a slot's PNG needs no code change.
/// `AssetCatalogTests` checks that this list and the catalog stay in sync.
public enum ArtworkSlot: String, CaseIterable, Sendable {
    case birthdayHero = "BirthdayHero"
    case homeHero = "HomeHero"
    case sanctuaryHero = "SanctuaryHero"
    case prayerHeader = "PrayerHeader"
    case quranHeader = "QuranHeader"
    case duasHeader = "DuasHeader"
    case nightModeBackdrop = "NightModeBackdrop"
    case silversCornerHeader = "SilversCornerHeader"
    case messagesHeader = "MessagesHeader"
    case togetherHero = "TogetherHero"

    /// Name to pass to `UIImage(named:)`; the Artwork folder provides a namespace.
    public var assetName: String { "Artwork/\(rawValue)" }

    /// Section of the artwork pack (section 4.2) expected to supply this slot.
    public var packSection: String {
        switch self {
        case .birthdayHero: "Home (or a dedicated birthday piece, if the pack has one)"
        case .homeHero, .sanctuaryHero: "Home"
        case .prayerHeader: "Prayer"
        case .quranHeader: "Quran"
        case .duasHeader: "Duas"
        case .nightModeBackdrop: "Night Mode"
        case .silversCornerHeader: "Silver's Corner"
        case .messagesHeader: "Messages"
        case .togetherHero: "Together"
        }
    }
}
