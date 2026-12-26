import Foundation
import XCTest
@testable import DeenBuddyKit

/// Approved decisions 8 and 13: Hamna can inspect, export, and delete all of
/// her application-managed data, and nothing is stored where those controls
/// cannot reach it.
final class DataControlTests: XCTestCase {
    private let secretName = "Zainab Secret-Name"

    private func populatedStack(at root: URL) throws -> LocalDataStack {
        let stack = LocalDataStack(rootDirectory: root)
        let today = try XCTUnwrap(LogicalDay(year: 2026, month: 11, day: 4))
        try stack.privateStore.save(NamePreference.custom(secretName), savedAt: Fixed.instant)
        try stack.privateStore.save(BirthdayPresentationRecord(outcome: .finished, completedAt: Fixed.instant), savedAt: Fixed.instant)
        try stack.privateStore.save(ExperiencePreference(experience: .focus), savedAt: Fixed.instant)
        try stack.privateStore.save(ExcusalLog(excusals: [Excusal(scope: .prayerTracking, firstDay: today, lastDay: today)]), savedAt: Fixed.instant)
        try stack.sharedStore.save(TogetherLedger(), savedAt: Fixed.instant)
        return stack
    }

    func testRegistryListsEveryRecordTypeInTheSources() throws {
        let pattern = try NSRegularExpression(pattern: #"struct\s+(\w+)\s*:\s*(PrivateRecord|SharedRecord)\b"#)
        var declared: Set<String> = []
        for url in RepositoryPaths.swiftFiles(under: RepositoryPaths.packageSources) {
            let text = try String(contentsOf: url, encoding: .utf8)
            for match in pattern.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                if let range = Range(match.range(at: 1), in: text) {
                    declared.insert(String(text[range]))
                }
            }
        }
        XCTAssertEqual(declared.count, 19, "update this count when adding a record type")
        XCTAssertEqual(Set(RecordRegistry.entries.map(\.typeName)), declared)
        XCTAssertEqual(Set(RecordRegistry.entries.map(\.recordKey)).count, RecordRegistry.entries.count)
        XCTAssertTrue(RecordRegistry.entries.allSatisfy { RecordKeyValidator.isValid($0.recordKey) })
    }

    func testInventoryListsEveryFileIncludingUnrecognizedOnes() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = try populatedStack(at: root)
        try Data("stray".utf8).write(to: stack.privateStore.directory.appendingPathComponent("notes.txt"))
        try Data("{}".utf8).write(to: stack.sharedStore.directory.appendingPathComponent("unknown.json"))
        try Data("x".utf8).write(to: root.appendingPathComponent("loose.bin"))

        let inventory = try stack.inventory()

        XCTAssertEqual(inventory.files.map(\.relativePath), [
            "Private/notes.txt",
            "Private/onboarding.birthday-presentation.json",
            "Private/personalization.display-name.json",
            "Private/personalization.experience.json",
            "Private/tracking.excusals.json",
            "Shared/together.ledger.json",
            "Shared/unknown.json",
            "loose.bin",
        ])
        XCTAssertEqual(inventory.unrecognizedFiles.map(\.relativePath), ["Private/notes.txt", "Shared/unknown.json", "loose.bin"])
        let byPath = Dictionary(uniqueKeysWithValues: inventory.files.map { ($0.relativePath, $0) })
        XCTAssertEqual(byPath["Private/tracking.excusals.json"]?.record?.typeName, "ExcusalLog")
        XCTAssertEqual(byPath["Shared/together.ledger.json"]?.domain, .shared)
        XCTAssertEqual(byPath["Private/notes.txt"]?.domain, .private)
        XCTAssertNil(byPath["loose.bin"]?.domain)
        XCTAssertEqual(byPath["Private/notes.txt"]?.byteCount, 5)
    }

    func testExportContainsEveryFileAndKeepsOtherBytesRecoverable() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = try populatedStack(at: root)
        let stray = Data([0xFF, 0x00, 0x7B])
        try stray.write(to: stack.privateStore.directory.appendingPathComponent("notes.bin"))

        let data = try stack.exportDocument(exportedAt: Fixed.instant)

        let document = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(document["format"] as? String, "deenbuddy.export")
        XCTAssertEqual(document["exportedAt"] as? String, "2026-11-04T18:00:00Z")
        let files = try XCTUnwrap(document["files"] as? [[String: Any]])
        XCTAssertEqual(files.compactMap { $0["path"] as? String }, try stack.inventory().files.map(\.relativePath))

        let name = try XCTUnwrap(files.first { $0["path"] as? String == "Private/personalization.display-name.json" })
        XCTAssertEqual(name["domain"] as? String, "private")
        XCTAssertEqual(name["recordKey"] as? String, NamePreference.recordKey)
        let content = try XCTUnwrap(name["content"] as? [String: Any])
        let payload = try XCTUnwrap(content["payload"] as? [String: Any])
        XCTAssertEqual(payload["customName"] as? String, secretName)

        let other = try XCTUnwrap(files.first { $0["path"] as? String == "Private/notes.bin" })
        XCTAssertNil(other["recordKey"])
        XCTAssertEqual((other["contentBase64"] as? String).flatMap { Data(base64Encoded: $0) }, stray)
    }

    func testDeleteAllDataRemovesBothDomainsAndAnythingElse() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let stack = try populatedStack(at: root)
        try Data("x".utf8).write(to: root.appendingPathComponent("loose.bin"))

        try stack.deleteAllData()

        XCTAssertTrue(try stack.inventory().isEmpty)
        XCTAssertNil(try stack.privateStore.load(NamePreference.self))
        XCTAssertNil(try stack.sharedStore.load(TogetherLedger.self))
        XCTAssertNoThrow(try LocalDataStack(rootDirectory: root.appendingPathComponent("missing")).deleteAllData())
    }

    /// Everything persistent goes through `LocalDataStack`, so inspection,
    /// export, and deletion see all of it. Only the companion chat is
    /// exempted from backups under its specific offline privacy requirement.
    func testAllPersistentDataGoesThroughTheDataStack() throws {
        let forbidden = [
            "@AppStorage", "@SceneStorage", "UserDefaults.standard.set", "NSUbiquitousKeyValueStore",
            "SecItemAdd", "createFile(", "import CoreData", "import SwiftData", "isExcludedFromBackup",
        ]
        let sources = RepositoryPaths.swiftFiles(under: RepositoryPaths.appSources)
            + RepositoryPaths.swiftFiles(under: RepositoryPaths.packageSources)
        XCTAssertFalse(sources.isEmpty)

        var findings: [String] = []
        for url in sources {
            let text = try String(contentsOf: url, encoding: .utf8)
            let allowed: [String]
            switch url.lastPathComponent {
            case "TogetherKeychain.swift": allowed = ["SecItemAdd"]
            case "DomainStore.swift": allowed = ["isExcludedFromBackup"]
            default: allowed = []
            }
            for token in forbidden where !allowed.contains(token) && text.contains(token) {
                findings.append("\(url.lastPathComponent): \(token)")
            }
            if text.contains(".write(to:"), url.lastPathComponent != "DomainStore.swift" {
                findings.append("\(url.lastPathComponent): .write(to:")
            }
        }
        XCTAssertEqual(findings, [])
    }
}
