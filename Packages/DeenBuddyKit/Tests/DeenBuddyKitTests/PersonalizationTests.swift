import Foundation
import XCTest
@testable import DeenBuddyKit

final class PersonalizationTests: XCTestCase {
    func testInitialPreferenceIsTheSuggestedShortName() {
        XCTAssertEqual(NamePreference.initial.choice, .shortName)
        XCTAssertEqual(NamePreference.initial.displayName, "Hamna")
    }

    func testFullAndShortNames() {
        XCTAssertEqual(NamePreference.full.displayName, "Hamna Tameez")
        XCTAssertEqual(NamePreference.shortName.displayName, "Hamna")
    }

    func testGreetingUsesTheDisplayName() {
        XCTAssertEqual(Greeting.salaam(to: NamePreference.initial.displayName), "Assalamu Alaikum, Hamna 🌷")
        XCTAssertEqual(Greeting.salaam(to: NamePreference.full.displayName), "Assalamu Alaikum, Hamna Tameez 🌷")
    }

    func testCustomNameIsNormalized() throws {
        XCTAssertEqual(try NamePreference.custom("  Hamna \n\t T.  ").displayName, "Hamna T.")
        XCTAssertEqual(try NamePreference.custom("Ham\u{0007}na").displayName, "Hamna")
        XCTAssertEqual(try NamePreference.custom("Hamna\u{2028}Jaan").displayName, "Hamna Jaan")
    }

    func testCustomNameRejectsEmptyInput() {
        for input in ["", "   ", "\n\t", "\u{0000}"] {
            XCTAssertThrowsError(try NamePreference.custom(input)) { error in
                XCTAssertEqual(error as? DisplayNameValidationError, .empty, input.debugDescription)
            }
        }
    }

    func testCustomNameLengthIsCountedInCharacters() throws {
        let forty = String(repeating: "🌷", count: DisplayNameValidator.maximumLength)
        XCTAssertEqual(try NamePreference.custom(forty).displayName, forty)

        XCTAssertThrowsError(try NamePreference.custom(String(repeating: "a", count: 41))) { error in
            XCTAssertEqual(error as? DisplayNameValidationError, .tooLong(maximum: 40))
        }
    }

    func testFormatCharactersInNamesArePreserved() throws {
        let family = "👩\u{200D}👩\u{200D}👧"
        XCTAssertEqual(try NamePreference.custom("Hamna \(family)").displayName, "Hamna \(family)")

        let withNonJoiner = "می\u{200C}خواهم"
        XCTAssertEqual(try NamePreference.custom(withNonJoiner).displayName, withNonJoiner)

        let urdu = "حمنہ"
        XCTAssertEqual(try NamePreference.custom(urdu).displayName, urdu)
    }

    func testResolveDescribesWhatTheNamePickerShows() {
        XCTAssertEqual(try NamePreference.resolve(choice: .shortName, customInput: "ignored").get(), .shortName)
        XCTAssertEqual(try NamePreference.resolve(choice: .fullName, customInput: "").get(), .full)
        XCTAssertEqual(try NamePreference.resolve(choice: .custom, customInput: " Hamna Jaan ").get().displayName, "Hamna Jaan")
        XCTAssertEqual(NamePreference.resolve(choice: .custom, customInput: "  "), .failure(.empty))
        XCTAssertEqual(NamePreference.resolve(choice: .custom, customInput: String(repeating: "a", count: 41)), .failure(.tooLong(maximum: 40)))
    }

    func testServiceRoundTripSurvivesRelaunch() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }

        let firstLaunch = PersonalizationService(store: LocalDataStack(rootDirectory: root).privateStore)
        XCTAssertEqual(firstLaunch.load().preference, .initial)
        try firstLaunch.save(NamePreference.custom("Hamna Jaan"))

        let secondLaunch = PersonalizationService(store: LocalDataStack(rootDirectory: root).privateStore)
        let loaded = secondLaunch.load()
        XCTAssertEqual(loaded.preference.displayName, "Hamna Jaan")
        XCTAssertNil(loaded.issue)
    }

    func testTamperedCustomNameIsTreatedAsCorruptedAndNotOverwritten() throws {
        let root = try makeTemporaryRoot()
        defer { removeTemporaryRoot(root) }
        let store = LocalDataStack(rootDirectory: root).privateStore
        try store.save(NamePreference.custom("Hamna"))

        let url = store.fileURL(for: NamePreference.self)
        var object = try jsonObject(at: url)
        object["payload"] = ["choice": "custom", "customName": String(repeating: "x", count: 500)]
        let tampered = try JSONSerialization.data(withJSONObject: object)
        try tampered.write(to: url)

        let loaded = PersonalizationService(store: store).load()
        XCTAssertEqual(loaded.preference, .initial)
        XCTAssertEqual(loaded.issue, .corrupted(recordKey: NamePreference.recordKey))
        XCTAssertEqual(try Data(contentsOf: url), tampered)
    }
}
