import Foundation
import XCTest
@testable import DeenBuddyKit

/// Section 3.1: the attribution is shown once, by the birthday presentation only.
/// These checks scan the app and package sources so that a later change cannot
/// quietly add the attribution to another screen.
final class AttributionPlacementTests: XCTestCase {
    private var productionSources: [URL] {
        RepositoryPaths.swiftFiles(under: RepositoryPaths.appSources)
            + RepositoryPaths.swiftFiles(under: RepositoryPaths.packageSources)
    }

    func testSourcesAreFound() {
        let names = Set(productionSources.map(\.lastPathComponent))
        XCTAssertTrue(names.isSuperset(of: ["GiftAttribution.swift", "BirthdayPresentationView.swift", "HomeDashboardView.swift"]))
    }

    func testCreatorNameIsWrittenOnlyInGiftAttribution() throws {
        let files = try filesContaining(["Ahmed Abdul Naoman", "Naoman", "Built for Hamna"])
        XCTAssertEqual(files, ["GiftAttribution.swift"])
    }

    func testOnlyTheBirthdayPresentationShowsTheAttribution() throws {
        let appFiles = try RepositoryPaths.swiftFiles(under: RepositoryPaths.appSources)
            .filter { try String(contentsOf: $0, encoding: .utf8).contains("GiftAttribution") }
            .map(\.lastPathComponent)
        XCTAssertEqual(appFiles, ["BirthdayPresentationView.swift"])
    }

    func testResourcesDoNotContainTheAttribution() throws {
        let plist = try String(contentsOf: RepositoryPaths.infoPlist, encoding: .utf8)
        XCTAssertFalse(plist.contains("Naoman"))
        XCTAssertFalse(plist.contains("Built for"))
    }

    private func filesContaining(_ needles: [String]) throws -> [String] {
        try productionSources
            .filter { url in
                let text = try String(contentsOf: url, encoding: .utf8)
                return needles.contains { text.contains($0) }
            }
            .map(\.lastPathComponent)
            .sorted()
    }
}
