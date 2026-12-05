import XCTest
@testable import ControllerKit

final class TestedControlTests: XCTestCase {
    func testPressedButtonsReturnNamesAndReleasedReturnNil() {
        XCTAssertEqual(ControllerInput.faceButton(button: .a, pressed: true).testedControl, "face.a")
        XCTAssertNil(ControllerInput.faceButton(button: .a, pressed: false).testedControl)
        XCTAssertEqual(ControllerInput.shoulder(button: .r1, pressed: true).testedControl, "shoulder.r1")
        XCTAssertNil(ControllerInput.shoulder(button: .r1, pressed: false).testedControl)
        XCTAssertEqual(ControllerInput.thumbstickButton(isLeft: true, pressed: true).testedControl, "l3")
        XCTAssertEqual(ControllerInput.thumbstickButton(isLeft: false, pressed: true).testedControl, "r3")
        XCTAssertNil(ControllerInput.thumbstickButton(isLeft: true, pressed: false).testedControl)
        XCTAssertEqual(ControllerInput.touchpadButton(pressed: true).testedControl, "touchpad.click")
        XCTAssertNil(ControllerInput.touchpadButton(pressed: false).testedControl)
        XCTAssertEqual(ControllerInput.auxiliary(button: .options, pressed: true).testedControl, "aux.options")
        XCTAssertNil(ControllerInput.auxiliary(button: .options, pressed: false).testedControl)
    }

    func testTriggerNeedsHalfPress() {
        XCTAssertNil(ControllerInput.trigger(button: .l2, value: 0.49).testedControl)
        XCTAssertEqual(ControllerInput.trigger(button: .l2, value: 0.5).testedControl, "trigger.l2")
    }

    func testThumbstickNeedsHalfTilt() {
        XCTAssertNil(ControllerInput.thumbstick(x: 0.35, y: 0.3, isLeft: true).testedControl)
        XCTAssertEqual(ControllerInput.thumbstick(x: 0.5, y: 0, isLeft: true).testedControl, "stick.left")
        XCTAssertEqual(ControllerInput.thumbstick(x: 0, y: -0.8, isLeft: false).testedControl, "stick.right")
    }

    func testDpadAndTouchpadNeedNonZeroPosition() {
        XCTAssertNil(ControllerInput.dpad(x: 0, y: 0).testedControl)
        XCTAssertEqual(ControllerInput.dpad(x: 0, y: 1).testedControl, "dpad")
        XCTAssertNil(ControllerInput.touchpad(x: 0, y: 0, isPrimary: true).testedControl)
        XCTAssertEqual(ControllerInput.touchpad(x: 0.45, y: 0.2, isPrimary: true).testedControl, "touchpad")
    }

    /// ScreenshotFixture의 -ACMockInput 입력은 '점검 완료' 문턱(6개)을 넘는다.
    /// 그래서 스크린샷 모드에서는 자동 평가 요청을 막아야 한다.
    func testScreenshotMockInputCrossesTestedThreshold() {
        let inputs: [ControllerInput] = [
            .faceButton(button: .a, pressed: true), .dpad(x: 0, y: 1),
            .trigger(button: .l2, value: 0.64),
            .thumbstick(x: 0.35, y: 0.3, isLeft: true),
            .thumbstickButton(isLeft: true, pressed: true),
            .thumbstickButton(isLeft: false, pressed: true),
            .touchpad(x: 0.45, y: 0.2, isPrimary: true),
            .touchpad(x: -0.4, y: -0.35, isPrimary: false),
            .touchpadButton(pressed: true)
        ]
        let tested = Set(inputs.compactMap(\.testedControl))
        XCTAssertGreaterThanOrEqual(tested.count, 6)
        XCTAssertEqual(tested, ["face.a", "dpad", "trigger.l2", "l3", "r3", "touchpad", "touchpad.click"])
    }
}
