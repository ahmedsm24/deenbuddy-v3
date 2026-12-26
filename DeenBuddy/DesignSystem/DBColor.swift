import DeenBuddyKit
import SwiftUI
import UIKit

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
    static let ivory = adaptive(Palette.ivory, night: 0x0A0A0A)
    static let blush = adaptive(Palette.blush, night: 0x322328)
    static let peach = adaptive(Palette.peach, night: 0x32261D)
    static let rose = adaptive(Palette.rose, night: 0xD7A2AF)
    static let sage = adaptive(Palette.sage, night: 0x243528)
    static let lavender = adaptive(Palette.lavender, night: 0x282235)
    static let plum = adaptive(Palette.plum, night: 0xE4C46D)
    static let charcoal = adaptive(Palette.charcoal, night: 0xFFF2DA)
    static let antiqueGold = adaptive(Palette.antiqueGold, night: 0xD4AF37)
    static let nightNavy = Color(Palette.nightNavy)

    static let textPrimary = adaptive(TextColorRole.primary, night: 0xFFF2DA)
    static let textSecondary = adaptive(TextColorRole.secondary, night: 0xCCBFAE)
    static let textAccent = adaptive(TextColorRole.accent, night: 0xE4C46D)
    static let textOnAccent = adaptive(TextColorRole.onAccent, night: 0x1B1406)

    static let card = adaptive(RGBColor(hex: 0xFFFFFF), night: 0x141414)
    static let hairline = adaptive(Palette.blush, night: 0x413727)

    private static func adaptive(_ light: RGBColor, night: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            if traits.userInterfaceStyle == .dark {
                return UIColor(
                    red: CGFloat((night >> 16) & 255) / 255,
                    green: CGFloat((night >> 8) & 255) / 255,
                    blue: CGFloat(night & 255) / 255,
                    alpha: 1
                )
            }
            return UIColor(red: CGFloat(light.red) / 255, green: CGFloat(light.green) / 255,
                           blue: CGFloat(light.blue) / 255, alpha: 1)
        })
    }
}
