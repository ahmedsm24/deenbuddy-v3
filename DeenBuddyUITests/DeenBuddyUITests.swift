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
        skipTour(in: app)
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
        skipTour(in: app)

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
        skipTour(in: app)
        XCTAssertTrue(element(app, "home.greeting").waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["home.settings"].isHittable)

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
        skipTour(in: app)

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

        app.tabBars.buttons["More"].tap()
        XCTAssertTrue(app.buttons["more.prayer"].waitForExistence(timeout: 5))
        app.buttons["more.prayer"].tap()
        XCTAssertTrue(element(app, "prayer").waitForExistence(timeout: 5))
        capture("13-prayer", app)
        app.navigationBars.buttons.element(boundBy: 0).tap()

        app.tabBars.buttons["Quran"].tap()
        settle()
        capture("14-quran-library", app)

        app.tabBars.buttons["More"].tap()
        XCTAssertTrue(app.buttons["more.duas"].waitForExistence(timeout: 5))
        app.buttons["more.duas"].tap()
        XCTAssertTrue(element(app, "duas.library").waitForExistence(timeout: 5))
        capture("15-duas", app)

        app.tabBars.buttons["Home"].tap()
        app.buttons["home.menu"].tap()
        XCTAssertTrue(app.buttons["menu.silversCorner"].waitForExistence(timeout: 5))
        app.buttons["menu.silversCorner"].tap()
        XCTAssertTrue(app.buttons["silver.memories"].waitForExistence(timeout: 5))
        settle()
        capture("16-silvers-corner", app)
    }

    @MainActor
    func testFiveTabsAndPersistedPersonalStudioChoices() {
        let app = makeApp(namespace: "personal-studio")
        app.launch()
        XCTAssertTrue(app.buttons["birthday.skip"].waitForExistence(timeout: 10))
        app.buttons["birthday.skip"].tap()
        skipTour(in: app)
        let tabBar = app.tabBars.firstMatch
        for label in ["Home", "Quran", "AI Companion", "Together", "More"] {
            XCTAssertTrue(tabBar.buttons[label].waitForExistence(timeout: 5), label)
        }
        XCTAssertEqual(tabBar.buttons.count, 5)

        tabBar.buttons["More"].tap()
        app.buttons["more.moments"].tap()
        XCTAssertTrue(app.buttons["moments.journal"].waitForExistence(timeout: 5))
        app.navigationBars["Moments"].buttons.firstMatch.tap()
        app.buttons["more.studio"].tap()
        let night = app.buttons["studio.theme.nightSanctuary"]
        let focus = app.buttons["studio.experience.focus"]
        XCTAssertTrue(night.waitForExistence(timeout: 5))
        night.tap()
        focus.tap()

        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["home.settings"].waitForExistence(timeout: 5))
        tabBar.buttons["More"].tap()
        app.buttons["more.studio"].tap()
        XCTAssertTrue(night.waitForExistence(timeout: 5))
        XCTAssertTrue(night.isSelected)
        XCTAssertTrue(focus.isSelected)
    }

    @MainActor
    func testHomeDuasAndQiblaShortcutsOpenTheirNativeScreens() {
        let app = makeApp(namespace: "home-duas-qibla")
        app.launch()
        XCTAssertTrue(app.buttons["birthday.skip"].waitForExistence(timeout: 10))
        app.buttons["birthday.skip"].tap()
        skipTour(in: app)
        for (shortcut, destination) in [("duas", "Duas"), ("qibla", "Qibla")] {
            let tile = app.buttons["home.tile.\(shortcut)"]
            for _ in 0..<7 where !tile.isHittable { app.swipeUp() }
            XCTAssertTrue(tile.isHittable)
            tile.tap()
            let navigation = app.navigationBars[destination]
            XCTAssertTrue(navigation.waitForExistence(timeout: 5))
            navigation.buttons.element(boundBy: 0).tap()
        }
    }

    @MainActor
    func testHomeQiblaRespondsAcrossCardAndForYouOpens() {
        let app = makeApp(namespace: "home-card-hit-regions")
        app.launch()
        XCTAssertTrue(app.buttons["birthday.skip"].waitForExistence(timeout: 10))
        app.buttons["birthday.skip"].tap()
        skipTour(in: app)
        let tile = app.buttons["home.tile.qibla"]
        for point in [CGVector(dx: 0.5, dy: 0.5), CGVector(dx: 0.1, dy: 0.5),
                      CGVector(dx: 0.2, dy: 0.2), CGVector(dx: 0.3, dy: 0.78)] {
            for _ in 0..<7 where !tile.isHittable { app.swipeUp() }
            XCTAssertTrue(tile.isHittable)
            tile.coordinate(withNormalizedOffset: point).tap()
            let screen = app.navigationBars["Qibla"]
            XCTAssertTrue(screen.waitForExistence(timeout: 5))
            screen.buttons.element(boundBy: 0).tap()
        }
        app.tabBars.buttons["More"].tap()
        app.buttons["more.moments"].tap()
        let forYou = app.buttons["moments.forYou"]
        XCTAssertTrue(forYou.waitForExistence(timeout: 5))
        forYou.tap()
        XCTAssertTrue(app.buttons["forYou.shareIdea"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testQuranContinueReadingSurvivesRelaunchAndListenMode() {
        let app = makeApp(namespace: "quran-continue-modes")
        app.launch()
        XCTAssertTrue(app.buttons["birthday.skip"].waitForExistence(timeout: 10))
        app.buttons["birthday.skip"].tap()
        skipTour(in: app)
        app.tabBars.buttons["Quran"].tap()
        let opening = app.buttons["quran.surah.1"]
        XCTAssertTrue(opening.waitForExistence(timeout: 10))
        opening.tap()
        let bookmark = app.buttons["quran.bookmark.1.1"]
        XCTAssertTrue(bookmark.waitForExistence(timeout: 5))
        bookmark.tap()
        app.navigationBars["Al-Faatiha"].buttons.element(boundBy: 0).tap()
        app.buttons["Listen"].tap()
        XCTAssertTrue(app.staticTexts["Streaming · Internet required"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        app.tabBars.buttons["Quran"].tap()
        let reading = app.buttons["quran.continue.reading"]
        XCTAssertTrue(reading.waitForExistence(timeout: 10))
        reading.tap()
        XCTAssertTrue(bookmark.waitForExistence(timeout: 5))
        XCTAssertEqual(bookmark.label, "Remove bookmark")
    }

    @MainActor
    func testCompanionGeneratesQuranExplanationAndDeletesChat() {
        let app = makeApp(namespace: "offline-companion")
        app.launch()
        XCTAssertTrue(app.buttons["birthday.skip"].waitForExistence(timeout: 10))
        app.buttons["birthday.skip"].tap()
        skipTour(in: app)
        let tile = app.buttons["home.companion"]
        for _ in 0..<5 where !tile.isHittable { app.swipeUp() }
        XCTAssertTrue(tile.isHittable)
        tile.tap()
        XCTAssertTrue(app.tabBars.buttons["AI Companion"].isSelected)
        app.buttons["What does the Quran say in 94:5?"].tap()
        app.buttons["companion.send"].tap()
        let sources = app.buttons["Retrieved Quran passages"]
        XCTAssertTrue(sources.waitForExistence(timeout: 150))
        let answer = app.staticTexts["companion.answer"].label.lowercased()
        XCTAssertTrue(answer.contains("ease"))
        sources.tap()
        XCTAssertTrue(app.staticTexts["Quran 94:5"].waitForExistence(timeout: 5))
        app.navigationBars["AI Companion"].buttons["Conversation options"].tap()
        app.buttons["Delete conversation"].tap()
        app.buttons["companion.delete.confirm"].tap()
        XCTAssertFalse(sources.exists)
    }

    @MainActor
    func testOfflineQuranBookmarksAndDhikrProgressPersist() {
        let app = makeApp(namespace: "offline-practice")
        app.launch()
        XCTAssertTrue(app.buttons["birthday.skip"].waitForExistence(timeout: 10))
        app.buttons["birthday.skip"].tap()
        skipTour(in: app)
        app.tabBars.buttons["Quran"].tap()
        let opening = app.buttons["quran.surah.1"]
        XCTAssertTrue(opening.waitForExistence(timeout: 10))
        opening.tap()
        let bookmark = app.buttons["quran.bookmark.1.1"]
        XCTAssertTrue(bookmark.waitForExistence(timeout: 5))
        bookmark.tap()
        XCTAssertEqual(bookmark.label, "Remove bookmark")

        app.tabBars.buttons["More"].tap()
        let dhikr = app.buttons["more.dhikr"]
        XCTAssertTrue(dhikr.waitForExistence(timeout: 5))
        dhikr.tap()
        let count = app.buttons["dhikr.count"]
        XCTAssertTrue(count.waitForExistence(timeout: 5))
        count.tap()
        count.tap()
        XCTAssertEqual(count.value as? String, "2 of 33")

        app.terminate()
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["More"].waitForExistence(timeout: 5))
        app.tabBars.buttons["More"].tap()
        dhikr.tap()
        XCTAssertTrue(count.waitForExistence(timeout: 5))
        XCTAssertEqual(count.value as? String, "2 of 33")
        app.tabBars.buttons["Quran"].tap()
        XCTAssertTrue(opening.waitForExistence(timeout: 10))
        opening.tap()
        XCTAssertTrue(bookmark.waitForExistence(timeout: 5))
        XCTAssertEqual(bookmark.label, "Remove bookmark")
    }

    // MARK: Helpers

    @MainActor
    @MainActor
    private func skipTour(in app: XCUIApplication) {
        let skip = app.buttons["appTour.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 10))
        skip.tap()
    }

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
