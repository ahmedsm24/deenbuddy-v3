import Foundation
import XCTest
@testable import DeenBuddyKit

/// Section 5 and approved decision 1: five experiences over one shared model.
final class ExperienceTests: XCTestCase {
    func testFiveExperiencesInSection5Order() {
        XCTAssertEqual(
            Experience.allCases.map(\.title),
            ["Sanctuary", "Deen Buddy", "Together", "Focus", "Personal Studio"]
        )
        XCTAssertEqual(Experience.default, .deenBuddy)
        XCTAssertTrue(Experience.allCases.allSatisfy { !$0.summary.isEmpty })
    }

    func testTheChosenExperienceIsAPrivatePreference() throws {
        XCTAssertEqual(ExperiencePreference.Domain.kind, .private)
        XCTAssertEqual(ExperiencePreference.dataCategories, [DataCategoryCatalog.personalPreferences])
        XCTAssertEqual(ExperiencePreference().experience, .deenBuddy)

        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let store = LocalDataStack(rootDirectory: root).privateStore
        try store.save(ExperiencePreference(experience: .sanctuary))
        XCTAssertEqual(try store.load(ExperiencePreference.self), ExperiencePreference(experience: .sanctuary))
    }

    /// Section 5: switching must not erase information or change privacy permissions.
    func testSwitchingExperienceRewritesOnlyItsOwnRecord() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = LocalDataStack(rootDirectory: root)
        let today = try XCTUnwrap(LogicalDay(year: 2026, month: 11, day: 4))
        try stack.privateStore.save(NamePreference.full, savedAt: Fixed.instant)
        try stack.privateStore.save(ExcusalLog(excusals: [Excusal(scope: .prayerTracking, firstDay: today, lastDay: today)]), savedAt: Fixed.instant)
        try stack.privateStore.save(ExperiencePreference(experience: .deenBuddy), savedAt: Fixed.instant)
        try stack.sharedStore.save(TogetherLedger(), savedAt: Fixed.instant)
        let experienceFile = "Private/\(ExperiencePreference.recordKey).json"
        let before = try contents(of: stack)

        for experience in Experience.allCases {
            try stack.privateStore.save(ExperiencePreference(experience: experience))
        }

        let after = try contents(of: stack)
        XCTAssertEqual(Set(after.keys), Set(before.keys))
        for (path, bytes) in before where path != experienceFile {
            XCTAssertEqual(after[path], bytes, path)
        }
        XCTAssertEqual(try stack.privateStore.load(ExperiencePreference.self)?.experience, .personalStudio)
    }

    private func contents(of stack: LocalDataStack) throws -> [String: Data] {
        var result: [String: Data] = [:]
        for file in try stack.inventory().files {
            result[file.relativePath] = try Data(contentsOf: stack.rootDirectory.appendingPathComponent(file.relativePath))
        }
        return result
    }
}
