import Foundation
import XCTest
@testable import DeenBuddyKit

/// A fresh data root under the system temporary directory, removed by the caller.
func makeTemporaryRoot() throws -> URL {
    let root = FileManager.default.temporaryDirectory
        .appendingPathComponent("DeenBuddyKitTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    return root
}

func removeTemporaryRoot(_ root: URL) {
    try? FileManager.default.removeItem(at: root)
}

/// Fixed instants with whole seconds, because records store ISO 8601 timestamps.
enum Fixed {
    /// 2026-11-04T18:00:00Z
    static let instant = Date(timeIntervalSince1970: 1_793_815_200)
}

/// Repository paths, resolved from this file's location:
/// `<repo>/Packages/DeenBuddyKit/Tests/DeenBuddyKitTests/TestSupport.swift`.
enum RepositoryPaths {
    static var root: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // DeenBuddyKitTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // DeenBuddyKit
            .deletingLastPathComponent() // Packages
            .deletingLastPathComponent() // repository root
    }

    static var appSources: URL { root.appendingPathComponent("DeenBuddy", isDirectory: true) }
    static var packageSources: URL {
        root.appendingPathComponent("Packages/DeenBuddyKit/Sources", isDirectory: true)
    }
    static var assetCatalog: URL {
        appSources.appendingPathComponent("Resources/Assets.xcassets", isDirectory: true)
    }
    static var infoPlist: URL { appSources.appendingPathComponent("Resources/Info.plist") }

    static func swiftFiles(under directory: URL) -> [URL] {
        guard let enumerator = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil) else {
            return []
        }
        return enumerator.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
    }
}

func jsonObject(at url: URL) throws -> [String: Any] {
    let data = try Data(contentsOf: url)
    return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
}
