import XCTest
import UIKit

final class Rotation: XCTestCase {
    // The phone LCD has a flat green centre in either landscape orientation.
    // Checking that region also works when XCTest stores a portrait raster.
    @MainActor
    func hasPhone(_ shot: XCUIScreenshot) -> Bool {
        guard let raster = shot.image.cgImage else { return false }
        let rect = CGRect(x: raster.width / 2 - 24, y: raster.height / 2 - 24,
                          width: 48, height: 48)
        guard let tile = raster.cropping(to: rect) else { return false }
        var pixel = [UInt8](repeating: 0, count: 4)
        let valid = pixel.withUnsafeMutableBytes { raw -> Bool in
            guard let context = CGContext(data: raw.baseAddress, width: 1, height: 1,
                bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.interpolationQuality = .high
            context.draw(tile, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return true
        }
        print("LCD", pixel)
        return valid && pixel[1] > 145 && Int(pixel[1]) - Int(pixel[2]) > 7
    }

    @MainActor
    func capture(_ name: String, _ game: XCUIApplication, phoneVisible: Bool = false) {
        sleep(3)
        let bounds = game.frame
        print("ORIENTATION", name, bounds)
        XCTAssertGreaterThan(bounds.width, bounds.height)
        var shot = XCUIScreen.main.screenshot()
        if phoneVisible {
            for _ in 0..<4 {
                if hasPhone(shot) { break }
                sleep(4)
                shot = XCUIScreen.main.screenshot()
            }
            XCTAssertTrue(hasPhone(shot), "Phone display missing in " + name)
        }
        let a = XCTAttachment(screenshot: shot)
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
        capture("05-phone", game, phoneVisible: true)
        phone.orientation = .landscapeLeft
        capture("06-return", game, phoneVisible: true)
    }
}
