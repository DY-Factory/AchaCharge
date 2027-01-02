import XCTest

final class AppearanceTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    private func launch(tab: String = "controller",
                        battery: String? = nil,
                        vendor: String = "DualSense",
                        subscribed: Bool = false,
                        mockLiveActivity: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ACScreenshot", "YES",
            "-isSubscribed", subscribed ? "YES" : "NO",
            "-ACTab", tab,
            "-AppleLanguages", "(en)",
            "-AppleLocale", "en_US",
            "-ACMockVendor", vendor
        ]
        if let battery { app.launchArguments += ["-ACMockBattery", battery] }
        if mockLiveActivity { app.launchArguments += ["-ACMockLiveActivity", "YES"] }
        app.launch()
        return app
    }

    func testSettingsThresholdPersistsAndInfoOpens() {
        let app = launch(tab: "setting")
        let threshold = app.buttons["settings.threshold"]
        XCTAssertTrue(threshold.waitForExistence(timeout: 10))
        threshold.tap()
        app.buttons["30%"].tap()
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["30%"].waitForExistence(timeout: 10))
        app.buttons["settings.threshold"].tap()
        app.buttons["20%"].tap()
        XCTAssertTrue(app.buttons["settings.pro"].exists)
        XCTAssertTrue(app.buttons["settings.restore"].exists)
        for _ in 0..<5 {
            if app.buttons["settings.info"].isHittable { break }
            app.swipeUp()
        }
        app.buttons["settings.info"].tap()
        XCTAssertTrue(app.staticTexts["v1.5.0"].waitForExistence(timeout: 5), app.debugDescription)
        app.terminate()
    }

    /// 시뮬레이터에는 메일 앱이 없어 주소 안내가 떠야 한다.
    func testContactShowsAddressWithoutMailApp() {
        let app = launch(tab: "setting")
        let contact = app.buttons["settings.contact"]
        XCTAssertTrue(contact.waitForExistence(timeout: 10))
        for _ in 0..<5 {
            if contact.isHittable { break }
            app.swipeUp()
        }
        contact.tap()
        let alert = app.alerts["contact@dy-solution.kr"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(alert.buttons["Copy Address"].exists)
        alert.buttons["Copy Address"].tap()
        XCTAssertFalse(alert.exists)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.lifetime = .keepAlways
        add(shot)
        app.terminate()
    }

    func testThresholdSyncBetweenSettingsAndController() {
        let app = launch(tab: "controller", battery: "0.72")
        XCTAssertTrue(app.buttons["controller.threshold"].waitForExistence(timeout: 10))
        app.buttons["tab.setting"].tap()
        XCTAssertTrue(app.buttons["settings.threshold"].waitForExistence(timeout: 10))
        app.buttons["settings.threshold"].tap()
        app.buttons["50%"].tap()
        XCTAssertTrue(app.staticTexts["50%"].waitForExistence(timeout: 5))

        // 설정에서 바꾼 값이 앱 재시작 없이 컨트롤러 탭에 즉시 반영되는지 확인
        app.buttons["tab.controller"].tap()
        XCTAssertTrue(app.staticTexts["Alert at 50% or below"].waitForExistence(timeout: 5))

        // 컨트롤러 탭에서 바꾼 값이 설정 탭에도 즉시 반영되는지 확인
        app.buttons["controller.threshold"].tap()
        app.buttons["20%"].tap()
        XCTAssertTrue(app.staticTexts["Alert at 20% or below"].waitForExistence(timeout: 5))
        app.buttons["tab.setting"].tap()
        XCTAssertTrue(app.staticTexts["20%"].waitForExistence(timeout: 5))
        app.terminate()
    }

    func testLiveActivityControlsAndDirectRewardedPassEntry() {
        let proApp = launch(tab: "controller", battery: "0.72", subscribed: true, mockLiveActivity: true)
        let controllerToggle = proApp.buttons["controller.liveActivity.toggle"]
        XCTAssertTrue(controllerToggle.waitForExistence(timeout: 10))
        XCTAssertTrue(proApp.staticTexts["ON"].exists)
        controllerToggle.tap()
        XCTAssertTrue(proApp.staticTexts["OFF"].waitForExistence(timeout: 5))

        proApp.buttons["tab.setting"].tap()
        let settingsToggle = proApp.buttons["settings.liveActivity.toggle"]
        for _ in 0..<4 where !settingsToggle.isHittable { proApp.swipeUp() }
        XCTAssertTrue(settingsToggle.waitForExistence(timeout: 5))
        XCTAssertTrue(proApp.staticTexts["OFF"].exists)
        settingsToggle.tap()
        XCTAssertTrue(proApp.staticTexts["ON"].waitForExistence(timeout: 5))
        proApp.terminate()

        let freeApp = launch(tab: "controller", battery: "0.72", subscribed: false)
        let controllerRewarded = freeApp.buttons["controller.rewardedPass"]
        for _ in 0..<3 where !controllerRewarded.isHittable { freeApp.swipeUp() }
        XCTAssertTrue(controllerRewarded.waitForExistence(timeout: 10))
        freeApp.buttons["tab.setting"].tap()
        XCTAssertTrue(freeApp.buttons["settings.rewardedPass"].waitForExistence(timeout: 10))
        freeApp.terminate()
    }

    func testProOpensExistingPurchaseScreen() {
        let app = launch(tab: "setting")
        XCTAssertTrue(app.buttons["settings.pro"].waitForExistence(timeout: 10))
        app.buttons["settings.pro"].tap()
        XCTAssertTrue(app.staticTexts["Upgrade to Pro"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["paywall.purchase"].exists)
        app.terminate()
    }

    /// 평생 이용권 구매 화면의 구성만 본다.
    /// UI 테스트 러너는 앱의 StoreKit 테스트 구성을 바꿀 권한이 없어(SKTestSession이 앱에 적용되지 않음)
    /// 구매 버튼을 누르면 실제 샌드박스 로그인 창이 뜬다. 구매 완료 흐름은 Xcode 실행(StoreKit 구성) 또는 샌드박스에서 직접 확인한다.
    func testLifetimePaywallFixture() {
        let app = XCUIApplication()
        app.launchArguments = ["-ACScreenshot", "YES", "-isSubscribed", "NO", "-ACPaywall", "YES", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.buttons["paywall.card.bundle"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Upgrade to Pro"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["paywall.liveActivityPreview"].exists)
        let bundle = app.buttons["paywall.card.bundle"]
        let ios = app.buttons["paywall.card.ios"]
        XCTAssertTrue(ios.waitForExistence(timeout: 5))
        XCTAssertTrue(bundle.isSelected)
        XCTAssertFalse(ios.isSelected)
        for text in ["Recommended", "All Devices Pro", "Pay once for lifetime access.", "$6.99", "Save 29%"] {
            XCTAssertTrue(bundle.label.contains(text), bundle.label)
        }
        XCTAssertTrue(ios.label.contains("$4.99"), ios.label)
        for _ in 0..<4 where !ios.isHittable { app.swipeUp() }
        ios.tap()
        XCTAssertTrue(ios.isSelected)
        XCTAssertFalse(bundle.isSelected)
        XCTAssertTrue(app.buttons["paywall.purchase"].isHittable)
        XCTAssertTrue(app.buttons["Restore Purchase"].exists)
        XCTAssertTrue(app.buttons["paywall.rewardedPass"].exists)
        for plan in ["Weekly Plan", "Monthly Plan", "Yearly Plan"] {
            XCTAssertFalse(app.buttons[plan].exists)
            XCTAssertFalse(app.staticTexts[plan].exists)
        }
        app.terminate()
    }

    func testPaywallShowsOnlyBundleWithoutIOSProduct() {
        let app = XCUIApplication()
        app.launchArguments = ["-ACScreenshot", "YES", "-isSubscribed", "NO", "-ACPaywall", "YES", "-ACMockPrices", "bundle",
                               "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let bundle = app.buttons["paywall.card.bundle"]
        XCTAssertTrue(bundle.waitForExistence(timeout: 10))
        XCTAssertTrue(bundle.isSelected)
        XCTAssertTrue(bundle.label.contains("$6.99"), bundle.label)
        XCTAssertFalse(bundle.label.contains("Save"), bundle.label)
        XCTAssertFalse(app.buttons["paywall.card.ios"].exists)
        app.terminate()
    }

    func testBatteryUnavailableIsDifferentFromZero() {
        for (level, label) in [("-1", "This controller doesn't provide battery info"), ("0", "0%"), ("0.72", "72%")] {
            let app = launch(battery: level)
            XCTAssertTrue(app.staticTexts[label].waitForExistence(timeout: 10), label)
            if level == "-1" { XCTAssertFalse(app.staticTexts["0%"].exists) }
            app.terminate()
        }
    }

    func testTabsPreserveBatteryWhenReturningFromTester() {
        let app = launch(battery: "0.72")
        XCTAssertTrue(app.staticTexts["72%"].waitForExistence(timeout: 10))
        app.buttons["tab.tester"].tap()
        XCTAssertTrue(app.staticTexts["Press a button to see its input"].waitForExistence(timeout: 10))
        app.buttons["tab.controller"].tap()
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(app.staticTexts["72%"].waitForExistence(timeout: 10))
        app.buttons["tab.setting"].tap()
        XCTAssertTrue(app.buttons["settings.threshold"].waitForExistence(timeout: 10))
        app.terminate()
    }

    func testDisconnectedGuideAndTester() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["Connect your controller"].waitForExistence(timeout: 10))
        app.terminate()
        app.launchArguments += ["-ACTab", "tester", "-ACMockBattery", "0.72", "-ACMockInput", "YES"]
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.staticTexts["64%"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["72%"].exists)
        let controls = app.descendants(matching: .any)
        XCTAssertTrue((controls["tester.stick.left"].value as? String)?.contains("L3") == true)
        XCTAssertTrue((controls["tester.stick.right"].value as? String)?.contains("R3") == true)
        XCTAssertEqual(controls["tester.touchpad"].value as? String, "1, 2")
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "Tester landscape"
        image.lifetime = .keepAlways
        add(image)
        app.terminate()
    }

    func testXboxTesterUsesXboxLayout() {
        let app = launch(tab: "tester", battery: "0.72", vendor: "Xbox Wireless Controller")
        XCUIDevice.shared.orientation = .landscapeLeft
        let controls = app.descendants(matching: .any)
        XCTAssertTrue(controls["RB"].waitForExistence(timeout: 10))
        XCTAssertTrue(controls["Xbox"].exists)
        XCTAssertTrue(controls["View"].exists)
        XCTAssertFalse(controls["R1"].exists)
        XCTAssertFalse(controls["PS"].exists)
        XCTAssertFalse(controls["tester.touchpad"].exists)
        app.terminate()
    }

    func testDualSenseInputsStartReleased() {
        let app = launch(tab: "tester", battery: "0.72")
        XCUIDevice.shared.orientation = .landscapeLeft
        let controls = app.descendants(matching: .any)
        XCTAssertTrue(controls["tester.touchpad"].waitForExistence(timeout: 10))
        XCTAssertEqual(controls["tester.touchpad"].value as? String, "0, 0")
        XCTAssertFalse((controls["tester.stick.left"].value as? String)?.contains("L3") == true)
        XCTAssertFalse((controls["tester.stick.right"].value as? String)?.contains("R3") == true)
        app.terminate()
    }
}
