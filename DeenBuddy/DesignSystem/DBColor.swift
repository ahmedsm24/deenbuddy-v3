import DeenBuddyKit
import SwiftUI

extension Color {
    init(_ rgb: RGBColor) {
        self.init(
            .sRGB,
            red: Double(rgb.red) / 255,
            green: Double(rgb.green) / 255,
            blue: Double(rgb.blue) / 255,
            opacity: 1
        )
    }
}

/// Section 4.3 palette plus the text roles verified in `DesignTokenTests`.
/// Rose and Antique Gold are decorative only: never use them for text.
enum DBColor {
    static let ivory = Color(Palette.ivory)
    static let blush = Color(Palette.blush)
    static let peach = Color(Palette.peach)
    static let rose = Color(Palette.rose)
    static let sage = Color(Palette.sage)
    static let lavender = Color(Palette.lavender)
    static let plum = Color(Palette.plum)
    static let charcoal = Color(Palette.charcoal)
    static let antiqueGold = Color(Palette.antiqueGold)
    static let nightNavy = Color(Palette.nightNavy)

    static let textPrimary = Color(TextColorRole.primary)
    static let textSecondary = Color(TextColorRole.secondary)
    static let textAccent = Color(TextColorRole.accent)
    static let textOnAccent = Color(TextColorRole.onAccent)

    static let card = Color.white
    static let hairline = blush
}
