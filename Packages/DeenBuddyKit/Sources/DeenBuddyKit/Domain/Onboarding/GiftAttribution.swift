import Foundation

/// The exact ceremonial attribution from section 3.1, shown only by the one-time
/// birthday presentation. It grants no access or privileges (section 3.3).
///
/// `AttributionPlacementTests` fails if the creator's name appears in any other
/// Swift source file, so keep this the only place it is written.
public enum GiftAttribution {
    public static let recipientLine = "Built for Hamna Tameez"
    public static let creatorLine = "by Ahmed Abdul Naoman"

    public static let dedication = "Deen Buddy began as a shared vision between Hamna Tameez and Ahmed Abdul Naoman."
    public static let origin = "Alhamdulillah, by the grace and wisdom of Allah, that vision is now a reality. Made just for you."
    public static let contactEmail = "ahmedabdulnaoman@gmail.com"

    public static var lines: [String] { [recipientLine, creatorLine] }
}
