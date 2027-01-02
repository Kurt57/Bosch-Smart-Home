import XCTest

/// Walks through the app against a bridge in demo mode (see .github/workflows/ios.yml).
final class ScreensTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
    }

    private func start(_ address: String = "http://127.0.0.1:8090", _ more: [String] = []) {
        app.launchArguments = ["-bridgeURL", address] + more
        app.launch()
    }

    private func see(_ text: String) {
        if app.staticTexts[text].firstMatch.waitForExistence(timeout: 60) { return }
        // what is there instead? (the log of the run shows these lines)
        for line in app.debugDescription.split(separator: "\n").filter({ $0.contains("label:") }).prefix(70) { print("SICHT \(line.prefix(170))") }
        XCTFail("„\(text)“ fehlt")
    }

    func testPages() {
        start()
        see("Gespart")
        for (tab, text) in [("Solar", "Verlauf"), ("Wärme", "Alle Daten"), ("Auto", "Geht die Rechnung auf?"), ("Auto", "Was 100 km kosten"), ("Setup", "Deine Bridge")] {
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
        // grey until the bridge has answered
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: back)
        if XCTWaiter().wait(for: [ready], timeout: 90) != .completed { see("Tabelle je Tag") }
        back.tap()
        see("Tabelle je Tag")
    }

    func testHouse() {
        start()
        let card = app.buttons["Dein Haus in 3D öffnen"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 60), "die Karte mit dem Haus fehlt")
        card.tap()
        let close = app.buttons["Schließen"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 60))
        app.swipeLeft()
        close.tap()
        see("Gespart")
    }

    func testFirstStart() {
        start("")
        see("Willkommen")
        see("Unterwegs")
    }

    /// Nobody answers at the home address (192.0.2.1 exists nowhere): the app has to go through Tailscale – here a
    /// test network on the same Mac (ios/Tailnet/node_test.go) – and find the bridge there.
    func testAway() {
        start("http://192.0.2.1:8090", ["-tailnet", "YES", "-tailControl", "http://127.0.0.1:8099"])
        let live = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Verbunden über Tailscale")).firstMatch
        XCTAssertTrue(live.waitForExistence(timeout: 90), "kein Weg durch den Tunnel")
        see("Gespart")
        app.tabBars.buttons["Setup"].tap()
        let way = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "über Tailscale")).firstMatch
        XCTAssertTrue(way.waitForExistence(timeout: 30))
    }
}
