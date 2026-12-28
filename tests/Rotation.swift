import XCTest

final class Rotation: XCTestCase {
    let phone = XCUIDevice.shared
    let game = XCUIApplication()
    func capture(_ name: String) {
        sleep(3)
        let bounds = game.frame
        print("ORIENTATION", name, bounds)
        XCTAssertGreaterThan(bounds.width, bounds.height)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    func testLandscape() {
        continueAfterFailure = true
        phone.orientation = .portrait
        game.launch()
        sleep(9)
        capture("01-start")
        phone.orientation = .landscapeLeft
        capture("02-left")
        game.coordinate(withNormalizedOffset: CGVector(dx: 0.21, dy: 0.47)).tap()
        capture("03-play")
        phone.orientation = .landscapeRight
        capture("04-right")
        game.coordinate(withNormalizedOffset: CGVector(dx: 0.73, dy: 0.063)).tap()
        capture("05-phone")
        phone.orientation = .landscapeLeft
        capture("06-return")
    }
}
