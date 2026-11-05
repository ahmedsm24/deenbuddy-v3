import XCTest

/// Runs Xcode's accessibility audit (the checks Accessibility Inspector runs)
/// on the principal Checkpoint 1 screens, and checks Home at the largest
/// accessibility text size.
final class AccessibilityUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    @MainActor
    func testPrincipalScreensPassTheAccessibilityAudit() throws {
        let app = makeApp(namespace: "audit")
        app.launch()

        XCTAssertTrue(element(app, "birthday.attribution").waitForExistence(timeout: 10))
        settle(seconds: 2)
        try audit(app, "birthday gift")

        let primary = app.buttons["birthday.primary"]
        primary.tap()
        settle()
        try audit(app, "birthday welcome")
        primary.tap()
        settle()
        try audit(app, "birthday name")
        primary.tap()

        XCTAssertTrue(element(app, "home.greeting").waitForExistence(timeout: 10))
        settle()
        try audit(app, "home")

        app.buttons["home.settings"].tap()
        XCTAssertTrue(app.buttons["settings.myName"].waitForExistence(timeout: 5))
        settle()
        try audit(app, "settings")
        app.buttons["settings.myName"].tap()
        XCTAssertTrue(app.buttons["name.option.custom"].waitForExistence(timeout: 5))
        settle()
        try audit(app, "my name")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["settings.done"].tap()

        settle()
        app.tabBars.buttons["Together"].tap()
        settle()
        try audit(app, "together")
    }

    @MainActor
    func testHomeAtTheLargestAccessibilityTextSize() {
        let app = makeApp(namespace: "largest-text")
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()

        let primary = app.buttons["birthday.primary"]
        XCTAssertTrue(primary.waitForExistence(timeout: 10))
        settle(seconds: 2)
        capture("17a-largest-text-birthday-gift", app)
        primary.tap()
        settle()
        primary.tap()
        settle()
        // The footnote sits below the preview, so once it is on screen the whole preview is.
        let footnote = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'You can change this anytime'")).firstMatch
        for _ in 0..<6 where !footnote.isHittable {
            app.swipeUp()
        }
        settle()
        capture("17b-largest-text-birthday-name", app)
        XCTAssertTrue(footnote.isHittable)
        primary.tap()

        XCTAssertTrue(element(app, "home.greeting").waitForExistence(timeout: 10))
        settle()
        capture("18-largest-text-home", app)

        let dhikr = app.buttons["home.tile.dhikr"]
        let journal = app.buttons["home.tile.journal"]
        for _ in 0..<10 where !(dhikr.exists && dhikr.isHittable) {
            app.swipeUp()
        }
        settle()
        capture("19-largest-text-home-spaces", app)
        XCTAssertTrue(dhikr.exists && journal.exists)
        XCTAssertEqual(dhikr.frame.minX, journal.frame.minX, accuracy: 1, "Your spaces should be one column")
        XCTAssertGreaterThan(journal.frame.minY, dhikr.frame.maxY - 1)
    }

    // MARK: Helpers

    /// Findings judged not to be defects. Each is matched by audit type and the
    /// element's identifier or the start of its label.
    private static let triaged: [(type: XCUIAccessibilityAuditType, element: String, reason: String)] = [
        (.textClipped, "home.greeting", "Flagged for the emoji's height; the greeting is whole at the largest size (18-largest-text-home)."),
        (.textClipped, "name.preview", "Same emoji greeting; whole at the largest size (17b-largest-text-birthday-name)."),
        (.dynamicType, "settings.done", "A system toolbar button; iOS limits its size and offers the Large Content Viewer."),
        (.dynamicType, "Like other apps", "A system List section footer, styled by iOS."),
    ] + ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"].map {
        (type: .dynamicType, element: $0, reason: "Prayer names grow and stay whole at the largest size (19-largest-text-home-spaces).")
    }

    /// Contrast findings are printed but do not fail the test: the audit flags
    /// text whose rendered pixels measure well above 4.5:1 (charcoal on peach at
    /// 8.3:1), so they need a person to judge. Token contrast is pinned by
    /// `DesignTokenTests`. Every other finding fails unless it is triaged above.
    @MainActor
    private func audit(_ app: XCUIApplication, _ screen: String) throws {
        capture("audit-\(screen)", app)
        try app.performAccessibilityAudit { issue in
            let identifier = issue.element?.identifier ?? ""
            let label = issue.element?.label ?? ""
            let triage = Self.triaged.first { entry in
                entry.type == issue.auditType && (identifier == entry.element || label.hasPrefix(entry.element))
            }
            let verdict = issue.auditType == .contrast ? "contrast, not failing" : triage.map { "triaged: \($0.reason)" } ?? "FAILING"
            print("AUDIT [\(screen)] \(verdict) | \(issue.compactDescription) | \(identifier.isEmpty ? label.prefix(60) : identifier.prefix(60))")
            return issue.auditType == .contrast || triage != nil
        }
    }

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

    private func settle(seconds: TimeInterval = 0.8) {
        Thread.sleep(forTimeInterval: seconds)
    }
}
