import SwiftUI

/// App typography follows the Figma font families and scales with Dynamic Type.
enum DBFont {
    static func display(_ style: Font.TextStyle = .largeTitle) -> Font {
        .custom("PlayfairDisplay-Regular", size: baseSize(style), relativeTo: style).weight(.semibold)
    }

    static func heading(_ style: Font.TextStyle = .title3) -> Font {
        .custom("PlayfairDisplay-Regular", size: baseSize(style), relativeTo: style).weight(.medium)
    }

    static func body(_ style: Font.TextStyle = .body) -> Font {
        .custom("DMSans-9ptRegular", size: baseSize(style), relativeTo: style)
    }

    static func arabic(_ style: Font.TextStyle = .title2) -> Font {
        .custom("NotoNaskhArabic-Regular", size: baseSize(style), relativeTo: style)
    }

    static let eyebrow = body(.caption).weight(.semibold)

    private static func baseSize(_ style: Font.TextStyle) -> CGFloat {
        switch style {
        case .largeTitle: 34
        case .title: 28
        case .title2: 22
        case .title3: 20
        case .headline, .body: 17
        case .callout: 16
        case .subheadline: 15
        case .footnote: 13
        case .caption: 12
        case .caption2: 11
        @unknown default: 17
        }
    }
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
