import Foundation
import XCTest
@testable import DeenBuddyKit

final class DesignTokenTests: XCTestCase {
    func testPaletteMatchesSection4_3() {
        let expected = [
            "Ivory": "#FFF9F3", "Blush": "#F6DDE2", "Peach": "#F8E2D4", "Rose": "#C98E9C",
            "Sage": "#A8BBA5", "Lavender": "#E9E1F1", "Plum": "#493847", "Charcoal": "#393337",
            "Antique Gold": "#C5A46D", "Night Navy": "#1A2332",
        ]
        XCTAssertEqual(Palette.all.count, expected.count)
        for (name, color) in Palette.all {
            XCTAssertEqual(color.hexString, expected[name], name)
        }
    }

    func testContrastMathMatchesKnownValues() {
        let black = DeenBuddyKit.RGBColor(hex: 0x000000)
        let white = DeenBuddyKit.RGBColor(hex: 0xFFFFFF)
        XCTAssertEqual(black.contrastRatio(with: white), 21, accuracy: 0.001)
        XCTAssertEqual(white.contrastRatio(with: white), 1, accuracy: 0.001)
        XCTAssertEqual(DeenBuddyKit.RGBColor(hex: 0x777777).contrastRatio(with: white), 4.48, accuracy: 0.01)
    }

    func testTextRolesMeetWCAGAAOnEveryLightSurface() {
        let roles = [("primary", TextColorRole.primary), ("secondary", TextColorRole.secondary), ("accent", TextColorRole.accent)]
        for surface in TextColorRole.surfaces {
            for (name, color) in roles {
                XCTAssertGreaterThanOrEqual(color.contrastRatio(with: surface), 4.5, "\(name) on \(surface)")
            }
        }
        XCTAssertGreaterThanOrEqual(TextColorRole.onAccent.contrastRatio(with: Palette.plum), 4.5)
        XCTAssertGreaterThanOrEqual(TextColorRole.primary.contrastRatio(with: Palette.sage), 4.5)
    }

    func testRoseAndGoldAreDecorativeOnly() {
        XCTAssertLessThan(Palette.rose.contrastRatio(with: Palette.ivory), 3.0)
        XCTAssertLessThan(Palette.antiqueGold.contrastRatio(with: Palette.ivory), 3.0)
    }
}
