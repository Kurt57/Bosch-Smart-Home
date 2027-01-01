import XCTest

/// Walks through the app against a bridge in demo mode (see .github/workflows/ios.yml).
final class ScreensTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
    }

    private func start(_ address: String = "http://127.0.0.1:8090") {
        app.launchArguments = ["-bridgeURL", address]
        app.launch()
    }

    private func see(_ text: String) {
        XCTAssertTrue(app.staticTexts[text].firstMatch.waitForExistence(timeout: 60), "„\(text)“ fehlt")
    }

    func testPages() {
        start()
        see("Gespart")
        for (tab, text) in [("Solar", "Verlauf"), ("Wärme", "Alle Daten"), ("Auto", "Was 100 km kosten"), ("Setup", "Deine Bridge")] {
            app.tabBars.buttons[tab].tap()
            see(text)
        }
    }

    func testAllData() {
        start()
        app.tabBars.buttons["Wärme"].tap()
        see("Alle Daten")
        app.staticTexts["Alle Daten"].firstMatch.tap()
        let back = app.buttons["Zeitraum davor"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 60))
        back.tap()
        see("Tabelle je Tag")
    }

    func testFirstStart() {
        start("")
        see("Willkommen")
    }
}
