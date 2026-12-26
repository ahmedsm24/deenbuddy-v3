import Foundation
import XCTest
@testable import DeenBuddyKit

/// Checks the app target's asset catalog and Info.plist from the repository
/// files, so they are verified on any platform with a Swift toolchain.
final class AssetCatalogTests: XCTestCase {
    private var artworkFolder: URL {
        RepositoryPaths.assetCatalog.appendingPathComponent("Artwork", isDirectory: true)
    }

    func testEveryArtworkSlotHasAnImageSet() throws {
        for slot in ArtworkSlot.allCases {
            let contents = artworkFolder.appendingPathComponent("\(slot.rawValue).imageset/Contents.json")
            let object = try jsonObject(at: contents)
            XCTAssertNotNil(object["images"] as? [[String: Any]], slot.rawValue)
            XCTAssertEqual(slot.assetName, "Artwork/\(slot.rawValue)")
        }
    }

    func testArtworkFolderContainsOnlyKnownSlots() throws {
        let names = try FileManager.default.contentsOfDirectory(atPath: artworkFolder.path)
            .filter { $0.hasSuffix(".imageset") }
            .map { String($0.dropLast(".imageset".count)) }
        XCTAssertEqual(Set(names), Set(ArtworkSlot.allCases.map(\.rawValue)))
    }

    /// `UIImage(named: "Artwork/HomeHero")` resolves only when the folder provides a namespace.
    func testArtworkFolderProvidesANamespace() throws {
        let object = try jsonObject(at: artworkFolder.appendingPathComponent("Contents.json"))
        let properties = try XCTUnwrap(object["properties"] as? [String: Any])
        XCTAssertEqual(properties["provides-namespace"] as? Bool, true)
    }

    /// An image file dropped into a slot must also be listed in its Contents.json
    /// (Xcode does this when the file is dragged onto the slot), or it is ignored.
    func testImageSetsContainOnlyReferencedFiles() throws {
        for slot in ArtworkSlot.allCases {
            let folder = artworkFolder.appendingPathComponent("\(slot.rawValue).imageset", isDirectory: true)
            let object = try jsonObject(at: folder.appendingPathComponent("Contents.json"))
            let images = try XCTUnwrap(object["images"] as? [[String: Any]])
            let referenced = Set(images.compactMap { $0["filename"] as? String })
            let present = Set(try FileManager.default.contentsOfDirectory(atPath: folder.path)).subtracting(["Contents.json"])
            XCTAssertEqual(present, referenced, slot.rawValue)
        }
    }

    func testAccentAndLaunchColorsMatchThePalette() throws {
        XCTAssertEqual(try catalogColor(named: "AccentColor"), Palette.plum)
        XCTAssertEqual(try catalogColor(named: "LaunchBackground"), Palette.ivory)
    }

    func testAppIconSetContainsItsUniversalImage() throws {
        let object = try jsonObject(at: RepositoryPaths.assetCatalog.appendingPathComponent("AppIcon.appiconset/Contents.json"))
        let images = try XCTUnwrap(object["images"] as? [[String: Any]])
        let name = try XCTUnwrap(images.first?["filename"] as? String)
        let png = try Data(contentsOf: RepositoryPaths.assetCatalog.appendingPathComponent("AppIcon.appiconset/\(name)"))
        XCTAssertEqual(Array(png.prefix(8)), [137, 80, 78, 71, 13, 10, 26, 10])
        XCTAssertEqual(Array(png.dropFirst(16).prefix(8)), [0, 0, 4, 0, 0, 0, 4, 0])
        XCTAssertEqual(png.dropFirst(25).first, 2, "App icon is opaque RGB")
    }

    func testInfoPlistUsesTheLaunchColorAndAllowsBothThemes() throws {
        let plist = try infoPlist()
        XCTAssertEqual(plist["CFBundleDisplayName"] as? String, "Deen Buddy")
        XCTAssertNil(plist["UIUserInterfaceStyle"])
        let launch = try XCTUnwrap(plist["UILaunchScreen"] as? [String: Any])
        XCTAssertEqual(launch["UIColorName"] as? String, "LaunchBackground")
    }

    /// Prayer and Qibla request foreground location only.
    func testInfoPlistDeclaresOnlyForegroundLocation() throws {
        let usageKeys = try infoPlist().keys.filter { $0.hasSuffix("UsageDescription") }
        XCTAssertEqual(usageKeys, ["NSLocationWhenInUseUsageDescription"])
    }

    // MARK: Helpers

    private func infoPlist() throws -> [String: Any] {
        let data = try Data(contentsOf: RepositoryPaths.infoPlist)
        return try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
    }

    private func catalogColor(named name: String) throws -> DeenBuddyKit.RGBColor {
        let object = try jsonObject(at: RepositoryPaths.assetCatalog.appendingPathComponent("\(name).colorset/Contents.json"))
        let colors = try XCTUnwrap(object["colors"] as? [[String: Any]])
        let color = try XCTUnwrap(colors.first?["color"] as? [String: Any])
        XCTAssertEqual(color["color-space"] as? String, "srgb")
        let components = try XCTUnwrap(color["components"] as? [String: String])
        func channel(_ key: String) throws -> UInt32 {
            let text = try XCTUnwrap(components[key], key)
            return try XCTUnwrap(UInt32(text.replacingOccurrences(of: "0x", with: ""), radix: 16), text)
        }
        let red = try channel("red")
        let green = try channel("green")
        let blue = try channel("blue")
        return DeenBuddyKit.RGBColor(hex: (red << 16) | (green << 8) | blue)
    }
}
