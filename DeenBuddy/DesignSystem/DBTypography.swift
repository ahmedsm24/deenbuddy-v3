import SwiftUI

/// Serif (New York) for headings, SF Pro for interface text. Every style is a
/// Dynamic Type text style so it scales with the user's text size.
enum DBFont {
    static func display(_ style: Font.TextStyle = .largeTitle) -> Font {
        .system(style, design: .serif, weight: .semibold)
    }

    static func heading(_ style: Font.TextStyle = .title3) -> Font {
        .system(style, design: .serif, weight: .medium)
    }

    static let eyebrow = Font.caption.weight(.semibold)
}

enum DBSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

enum DBRadius {
    static let hero: CGFloat = 28
    static let card: CGFloat = 22
    static let tile: CGFloat = 18
    static let chip: CGFloat = 16
}

extension Text {
    /// Small uppercase label above a heading.
    func eyebrowStyle() -> some View {
        font(DBFont.eyebrow)
            .textCase(.uppercase)
            .tracking(1.4)
            .foregroundStyle(DBColor.textSecondary)
    }
}
