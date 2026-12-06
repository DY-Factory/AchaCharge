import XCTest
import GameController
@testable import ControllerKit

final class ControllerKitTests: XCTestCase {
    private final class SpyDelegate: GameControllerDelegate {
        var connected = 0
        var disconnected = 0
        func didConnectedController() { connected += 1 }
        func didDisConnectedController() { disconnected += 1 }
    }

    /// ControllerModel 과 TesterModel 처럼 두 구독자가 동시에 연결/해제 이벤트를 받아야 한다.
    func testAllDelegatesReceiveConnectionEvents() {
        let first = SpyDelegate()
        let second = SpyDelegate()
        GameControllerManager.shared.addDelegate(first)
        GameControllerManager.shared.addDelegate(second)

        NotificationCenter.default.post(name: .GCControllerDidConnect, object: nil)
        NotificationCenter.default.post(name: .GCControllerDidDisconnect, object: nil)

        XCTAssertEqual([first.connected, second.connected], [1, 1])
        XCTAssertEqual([first.disconnected, second.disconnected], [1, 1])
    }

    /// 이름에 Xbox가 들어가면 Xbox 배치, 나머지(가상 Gamepad 포함)는 PlayStation 배치다.
    func testLayoutFromProductName() {
        XCTAssertEqual(ControllerLayout(productName: "Xbox Wireless Controller"), .xbox)
        XCTAssertEqual(ControllerLayout(productName: "Xbox One"), .xbox)
        XCTAssertEqual(ControllerLayout(productName: "DualSense Wireless Controller"), .playStation)
        XCTAssertEqual(ControllerLayout(productName: "Gamepad"), .playStation)
    }

    func testBatteryReadsReflectChangesAndDisconnection() throws {
        let initial = Controller(controllerCount: 1, batteryLevel: 0.80, batteryState: .discharging,
                                 vendorName: "DualSense", layout: .playStation)
        let changed = Controller(controllerCount: 2, batteryLevel: 0.45, batteryState: .charging,
                                 vendorName: "Xbox", layout: .xbox)
        var snapshot: Controller? = initial
        let manager = GameControllerManager { snapshot }
        XCTAssertEqual(manager.getControlelrInfo()?.batteryLevel, initial.batteryLevel)
        snapshot = changed
        let battery = try XCTUnwrap(manager.getBatteryInfo())
        XCTAssertEqual(battery.level, changed.batteryLevel)
        XCTAssertEqual(battery.state, BatteryState.charging.rawValue)
        snapshot = initial
        XCTAssertEqual(manager.getBatteryInfo()?.state, BatteryState.discharging.rawValue)
        snapshot = changed
        let info = try XCTUnwrap(manager.getControlelrInfo())
        XCTAssertEqual(info.batteryLevel, changed.batteryLevel)
        XCTAssertEqual(info.batteryState, .charging)
        XCTAssertEqual(info.controllerCount, 2)
        XCTAssertEqual(info.vendorName, "Xbox")
        XCTAssertEqual(info.layout, .xbox)
        snapshot = nil
        XCTAssertNil(manager.getControlelrInfo())
        XCTAssertNil(manager.getBatteryInfo())
    }

    private final class InputSpy: ControllerInputDelegate {
        var inputs: [ControllerInput] = []
        var onInput: (() -> Void)?
        func didUpdateControllerInput(input: ControllerInput) {
            inputs.append(input)
            onInput?()
        }
    }

    func testThumbstickClicksSendIndependentPressAndReleaseEvents() throws {
        let manager = GameControllerManager.shared
        let previousDelegate = manager.inputDelegate
        defer { manager.inputDelegate = previousDelegate }
        let spy = InputSpy()
        manager.inputDelegate = spy
        let controller = GCController.withExtendedGamepad()
        let gamepad = try XCTUnwrap(controller.extendedGamepad)
        let left = try XCTUnwrap(gamepad.leftThumbstickButton)
        let right = try XCTUnwrap(gamepad.rightThumbstickButton)
        manager.setupControllerInputHandlers(for: controller)

        let received = expectation(description: "L3 and R3 press and release")
        received.expectedFulfillmentCount = 4
        spy.onInput = { received.fulfill() }
        left.setValue(1)
        right.setValue(1)
        left.setValue(0)
        right.setValue(0)
        wait(for: [received], timeout: 3)
        XCTAssertEqual(spy.inputs, [
            .thumbstickButton(isLeft: true, pressed: true),
            .thumbstickButton(isLeft: false, pressed: true),
            .thumbstickButton(isLeft: true, pressed: false),
            .thumbstickButton(isLeft: false, pressed: false)
        ])
    }

    func testTesterGesturePolicyIsAppliedAndCanBeRestored() throws {
        let manager = GameControllerManager.shared
        let previousState = manager.allowsSystemGestures
        defer { manager.allowsSystemGestures = previousState }
        let controller = GCController.withExtendedGamepad()
        let gamepad = try XCTUnwrap(controller.extendedGamepad)
        let create = try XCTUnwrap(gamepad.buttonOptions)
        let home = try XCTUnwrap(gamepad.buttonHome)

        manager.allowsSystemGestures = false
        manager.setupControllerInputHandlers(for: controller)
        XCTAssertEqual(create.preferredSystemGestureState, .disabled)
        XCTAssertEqual(home.preferredSystemGestureState, .disabled)

        manager.allowsSystemGestures = true
        manager.setupControllerInputHandlers(for: controller)
        XCTAssertEqual(create.preferredSystemGestureState, .enabled)
        XCTAssertEqual(home.preferredSystemGestureState, .enabled)
    }
}
