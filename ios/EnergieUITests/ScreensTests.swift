import XCTest

/// Walks through every page against a bridge in demo mode and takes pictures.
/// Started by .github/workflows/ios.yml, which runs `shc_bridge.py serve --demo`.
final class ScreensTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = true
    }

    private func shot(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    private func walk(_ name: String, _ screens: Int) {
        sleep(3)
        shot("\(name)-1")
        guard screens > 1 else { return }
        for index in 2 ... screens {
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.82))
            from.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.2)), withVelocity: .default, thenHoldForDuration: 0.3)
            sleep(1)
            shot("\(name)-\(index)")
        }
    }

    func testPages() {
        app.launchArguments = ["-bridgeURL", "http://127.0.0.1:8090"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Jetzt"].firstMatch.waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts["Gespart"].waitForExistence(timeout: 30))
        walk("1-jetzt", 3)
        app.tabBars.buttons["Solar"].tap()
        XCTAssertTrue(app.staticTexts["Verlauf"].waitForExistence(timeout: 30))
        walk("2-solar", 6)
        app.tabBars.buttons["Wärme"].tap()
        XCTAssertTrue(app.staticTexts["Alle Daten"].waitForExistence(timeout: 30))
        walk("3-waerme", 4)
        app.tabBars.buttons["Auto"].tap()
        XCTAssertTrue(app.staticTexts["Was 100 km kosten"].waitForExistence(timeout: 30))
        walk("5-auto", 7)
        app.tabBars.buttons["Setup"].tap()
        walk("6-setup", 2)
    }

    func testAllData() {
        app.launchArguments = ["-bridgeURL", "http://127.0.0.1:8090"]
        app.launch()
        app.tabBars.buttons["Wärme"].tap()
        let link = app.staticTexts["Alle Daten"]
        XCTAssertTrue(link.waitForExistence(timeout: 30))
        link.tap()
        XCTAssertTrue(app.buttons["Zeitraum davor"].firstMatch.waitForExistence(timeout: 30))
        app.buttons["Zeitraum davor"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Tabelle je Tag"].waitForExistence(timeout: 30))
        walk("4-daten-monat", 4)
    }

    func testFirstStart() {
        app.launchArguments = ["-bridgeURL", ""]
        app.launch()
        XCTAssertTrue(app.staticTexts["Willkommen"].waitForExistence(timeout: 20))
        shot("0-start")
    }
}
