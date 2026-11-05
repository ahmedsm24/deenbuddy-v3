import XCTest

/// Each test launches the app with its own data root through the debug-only
/// `-DeenBuddyStorageNamespace` argument, so tests start from a first launch
/// and relaunches within a test keep their data.
final class DeenBuddyUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testBirthdayPresentationAppearsOnlyOnce() {
        let app = makeApp(namespace: "show-once")
        app.launch()

        XCTAssertTrue(element(app, "birthday.attribution").waitForExistence(timeout: 10))
        app.buttons["birthday.skip"].tap()
        XCTAssertTrue(element(app, "home.greeting").waitForExistence(timeout: 10))

        app.terminate()
        app.launch()

        XCTAssertTrue(element(app, "home.greeting").waitForExistence(timeout: 10))
        XCTAssertFalse(element(app, "birthday.attribution").exists)
        XCTAssertFalse(app.buttons["birthday.skip"].exists)
    }

    @MainActor
    func testFullNameChosenDuringIntroductionGreetsAndPersists() {
        let app = makeApp(namespace: "full-name")
        app.launch()

        let primary = app.buttons["birthday.primary"]
        XCTAssertTrue(primary.waitForExistence(timeout: 10))
        primary.tap() // Open your gift
        primary.tap() // Continue
        app.buttons["name.option.fullName"].tap()
        primary.tap() // Begin

        let greeting = element(app, "home.greeting")
        XCTAssertTrue(greeting.waitForExistence(timeout: 10))
        XCTAssertEqual(greeting.label, "Assalamu Alaikum, Hamna Tameez 🌷")

        app.terminate()
        app.launch()

        XCTAssertTrue(greeting.waitForExistence(timeout: 10))
        XCTAssertEqual(greeting.label, "Assalamu Alaikum, Hamna Tameez 🌷")
    }

    @MainActor
    func testCustomNameFromSettingsUpdatesGreeting() {
        let app = makeApp(namespace: "custom-name")
        app.launch()

        XCTAssertTrue(app.buttons["birthday.skip"].waitForExistence(timeout: 10))
        app.buttons["birthday.skip"].tap()
        // A tap during the cross-fade from the introduction is not delivered to Home.
        XCTAssertTrue(element(app, "home.greeting").waitForExistence(timeout: 10))
        settle()

        app.buttons["home.settings"].tap()
        XCTAssertTrue(app.buttons["settings.myName"].waitForExistence(timeout: 5))
        app.buttons["settings.myName"].tap()
        XCTAssertTrue(app.buttons["name.option.custom"].waitForExistence(timeout: 5))
        app.buttons["name.option.custom"].tap()
        let field = app.textFields["name.custom.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Hamna T.\n")
        app.buttons["myName.save"].tap()
        app.buttons["settings.done"].tap()

        let greeting = element(app, "home.greeting")
        XCTAssertTrue(greeting.waitForExistence(timeout: 5))
        XCTAssertEqual(greeting.label, "Assalamu Alaikum, Hamna T. 🌷")
    }

    /// Walks the Checkpoint 1 screens and attaches a screenshot of each to the
    /// test result. Export them with `xcrun xcresulttool export attachments`.
    @MainActor
    func testCaptureCheckpointScreenshots() {
        let app = makeApp(namespace: "screenshots")
        app.launch()

        XCTAssertTrue(element(app, "birthday.attribution").waitForExistence(timeout: 10))
        settle(seconds: 2) // the attribution fades in
        capture("01-birthday-gift", app)

        let primary = app.buttons["birthday.primary"]
        primary.tap()
        settle()
        capture("02-birthday-welcome", app)
        primary.tap()
        settle()
        capture("03-birthday-name", app)
        primary.tap()

        XCTAssertTrue(element(app, "home.greeting").waitForExistence(timeout: 10))
        settle()
        capture("04-home", app)
        app.swipeUp()
        settle()
        capture("05-home-scrolled", app)
        app.swipeDown()

        app.buttons["home.menu"].tap()
        settle()
        capture("06-all-features-menu", app)
        app.buttons["menu.close"].tap()

        app.buttons["home.settings"].tap()
        settle()
        capture("07-settings", app)
        app.buttons["settings.myName"].tap()
        settle()
        capture("08-my-name", app)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["settings.done"].tap()

        app.tabBars.buttons["Together"].tap()
        settle()
        capture("09-together", app)
        app.buttons["together.invite"].tap()
        settle()
        capture("10-together-invite-info", app)
        app.buttons["together.invite.done"].tap()
        app.swipeUp()
        settle()
        capture("11-together-example", app)
        app.swipeUp()
        settle()
        capture("12-together-sharing-boundary", app)

        app.tabBars.buttons["Prayer"].tap()
        settle()
        capture("13-prayer-coming-soon", app)

        app.tabBars.buttons["Quran"].tap()
        settle()
        capture("14-quran-coming-soon", app)

        app.tabBars.buttons["Duas"].tap()
        settle()
        capture("15-duas-coming-soon", app)

        app.tabBars.buttons["Home"].tap()
        app.buttons["home.menu"].tap()
        XCTAssertTrue(app.buttons["menu.silversCorner"].waitForExistence(timeout: 5))
        app.buttons["menu.silversCorner"].tap()
        XCTAssertTrue(element(app, "upcoming.title").waitForExistence(timeout: 5))
        settle()
        capture("16-silvers-corner-coming-soon", app)
    }

    // MARK: Helpers

    @MainActor
    private func makeApp(namespace: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-DeenBuddyStorageNamespace", "\(namespace)-\(UUID().uuidString)"]
        return app
    }

    @MainActor
    private func element(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    @MainActor
    private func capture(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Lets transitions finish, so captures are not mid-animation and taps are not dropped.
    private func settle(seconds: TimeInterval = 0.8) {
        Thread.sleep(forTimeInterval: seconds)
    }
}
