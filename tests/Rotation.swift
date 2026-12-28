import XCTest

final class Rotation: XCTestCase {
    @MainActor
    func capture(_ name: String, _ game: XCUIApplication) {
        sleep(3)
        let bounds = game.frame
        print("ORIENTATION", name, bounds)
        XCTAssertGreaterThan(bounds.width, bounds.height)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    @MainActor
    func testLandscape() {
        let phone = XCUIDevice.shared
        let game = XCUIApplication()
        continueAfterFailure = true
        phone.orientation = .portrait
        game.launch()
        sleep(9)
        capture("01-start", game)
        phone.orientation = .landscapeLeft
        capture("02-left", game)
        game.coordinate(withNormalizedOffset: CGVector(dx: 0.21, dy: 0.47)).tap()
        capture("03-play", game)
        phone.orientation = .landscapeRight
        capture("04-right", game)
        game.coordinate(withNormalizedOffset: CGVector(dx: 0.67, dy: 0.063)).tap()
        capture("05-phone", game)
        phone.orientation = .landscapeLeft
        capture("06-return", game)
    }
}
