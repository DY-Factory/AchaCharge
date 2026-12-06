import XCTest

/// 설정의 '앱 평가하기' 진입점 검증. 시뮬레이터에는 App Store가 없고 앱 밖으로 나가므로 탭은 하지 않는다.
final class ReviewEntryTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    func testSettingsShowsRateAppRow() {
        let app = XCUIApplication()
        app.launchArguments = ["-ACScreenshot", "YES", "-ACTab", "setting", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        let rate = app.buttons["settings.rate"]
        XCTAssertTrue(rate.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(rate.label.contains("Rate the App"), rate.label)
        app.terminate()
    }
}
