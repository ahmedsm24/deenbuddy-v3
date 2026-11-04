import Foundation

/// The exact ceremonial attribution from section 3.1, shown only by the one-time
/// birthday presentation. It grants no access or privileges (section 3.3).
///
/// `AttributionPlacementTests` fails if the creator's name appears in any other
/// Swift source file, so keep this the only place it is written.
public enum GiftAttribution {
    public static let recipientLine = "Built for Hamna Tameez"
    public static let creatorLine = "by Ahmed Abdul Naoman"

    public static var lines: [String] { [recipientLine, creatorLine] }
}
