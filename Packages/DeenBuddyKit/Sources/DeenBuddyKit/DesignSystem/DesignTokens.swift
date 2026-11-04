import Foundation

public struct RGBColor: Hashable, Sendable, CustomStringConvertible {
    public let red: UInt8
    public let green: UInt8
    public let blue: UInt8

    public init(hex: UInt32) {
        red = UInt8((hex >> 16) & 0xFF)
        green = UInt8((hex >> 8) & 0xFF)
        blue = UInt8(hex & 0xFF)
    }

    public var hexString: String {
        let value = (Int(red) << 16) | (Int(green) << 8) | Int(blue)
        let digits = String(value, radix: 16, uppercase: true)
        return "#" + String(repeating: "0", count: 6 - digits.count) + digits
    }

    public var description: String { hexString }

    /// WCAG 2.x relative luminance.
    public var relativeLuminance: Double {
        func linear(_ channel: UInt8) -> Double {
            let value = Double(channel) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// WCAG 2.x contrast ratio, from 1 to 21.
    public func contrastRatio(with other: RGBColor) -> Double {
        let lighter = max(relativeLuminance, other.relativeLuminance)
        let darker = min(relativeLuminance, other.relativeLuminance)
        return (lighter + 0.05) / (darker + 0.05)
    }
}

/// Color palette from section 4.3.
public enum Palette {
    public static let ivory = RGBColor(hex: 0xFFF9F3)
    public static let blush = RGBColor(hex: 0xF6DDE2)
    public static let peach = RGBColor(hex: 0xF8E2D4)
    public static let rose = RGBColor(hex: 0xC98E9C)
    public static let sage = RGBColor(hex: 0xA8BBA5)
    public static let lavender = RGBColor(hex: 0xE9E1F1)
    public static let plum = RGBColor(hex: 0x493847)
    public static let charcoal = RGBColor(hex: 0x393337)
    public static let antiqueGold = RGBColor(hex: 0xC5A46D)
    public static let nightNavy = RGBColor(hex: 0x1A2332)

    public static let all: [(name: String, color: RGBColor)] = [
        ("Ivory", ivory), ("Blush", blush), ("Peach", peach), ("Rose", rose),
        ("Sage", sage), ("Lavender", lavender), ("Plum", plum), ("Charcoal", charcoal),
        ("Antique Gold", antiqueGold), ("Night Navy", nightNavy),
    ]
}

/// Semantic roles for text. Rose and Antique Gold fall below 4.5:1 on the light
/// surfaces, so they are decorative only and never used for text.
public enum TextColorRole {
    public static let primary = Palette.charcoal
    /// Not in the section 4.3 palette: a darkened charcoal tint, because 70% charcoal
    /// fails 4.5:1 on Blush.
    public static let secondary = RGBColor(hex: 0x625A5D)
    public static let accent = Palette.plum
    /// Text on Plum-filled buttons.
    public static let onAccent = Palette.ivory

    /// Light surfaces that carry body text.
    public static let surfaces: [RGBColor] = [Palette.ivory, Palette.blush, Palette.peach, Palette.lavender]
}
