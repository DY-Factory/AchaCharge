//
//  TesterModel.swift
//  Controllers
//
//  Created by 강동영 on 5/26/25.
//

import SwiftUI
import ControllerKit

final class TesterModel: ObservableObject {
    // 연결 상태
    @Published var isConnected: Bool = false {
        didSet {
            UserDefaults.shared.setValue(isConnected, forKey: StringKey.CONTROLLER_CONNECTED)
        }
    }
    @Published var batteryLevel: Float = 0.0
    @Published var vendorName: String = ""
    @Published var hasBatteryInfo = false
    /// 연결된 컨트롤러의 버튼 배치. 연결 전에는 PlayStation 배치로 보여 준다.
    @Published var layout: ControllerLayout = .playStation
    
    // 버튼 상태
    @Published var buttonA: Bool = false
    @Published var buttonB: Bool = false
    @Published var buttonX: Bool = false
    @Published var buttonY: Bool = false
    
    // 어깨 버튼 상태
    @Published var buttonL1: Bool = false
    @Published var buttonR1: Bool = false
    
    // 트리거 값
    @Published var triggerL2: Float = 0.0
    @Published var triggerR2: Float = 0.0
    
    // D-패드 및 스틱 값
    @Published var dpadX: Float = 0.0
    @Published var dpadY: Float = 0.0
    @Published var leftStickX: Float = 0.0
    @Published var leftStickY: Float = 0.0
    @Published var rightStickX: Float = 0.0
    @Published var rightStickY: Float = 0.0
    @Published var buttonL3: Bool = false
    @Published var buttonR3: Bool = false

    // 터치패드 (DualSense·DualShock). 손가락이 닿지 않으면 nil
    @Published var touchPrimary: CGPoint?
    @Published var touchSecondary: CGPoint?
    @Published var touchpadPressed: Bool = false
    
    // 기타 버튼
    @Published var buttonOptions: Bool = false
    @Published var buttonMenu: Bool = false
    @Published var buttonHome: Bool = false
    
    /// 이번 방문에서 확실히 써 본 입력. 평가 요청의 '점검 완료' 판단에 쓴다.
    private(set) var testedControls = Set<String>()

    private let manager = GameControllerManager.shared
    
    init() {
        #if DEBUG
        // 스크린샷 모드에서는 시뮬레이터의 가상 컨트롤러를 무시하고 실행 인자 상태만 보여 준다.
        if ScreenshotFixture.isEnabled {
            if let mock = ScreenshotFixture.mockController {
                isConnected = true
                vendorName = mock.vendorName
                batteryLevel = mock.batteryLevel
                hasBatteryInfo = mock.hasBatteryInfo
                layout = ControllerLayout(productName: mock.vendorName)
                if UserDefaults.standard.bool(forKey: "ACMockInput") {
                    // 실제 입력과 같은 상태 갱신 경로로 화면을 검증한다.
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
                    inputs.forEach { didUpdateControllerInput(input: $0) }
                }
            }
            return
        }
        #endif
        manager.addDelegate(self)
        manager.inputDelegate = self
        setupController()
        // Tester 탭을 처음 열기 전에 이미 연결된 컨트롤러가 있으면 연결 상태를 바로 반영한다.
        if manager.getControlelrInfo() != nil {
            didConnectedController()
        }
    }
    
    /// 테스터가 보이는 동안 Create·홈 버튼 입력을 시스템 제스처 판단 없이 바로 받는다.
    func setupController() {
        manager.allowsSystemGestures = false
        manager.setupControllerInputHandlers()
    }
    
    func restoreSystemGestures() {
        manager.allowsSystemGestures = true
    }

    /// 테스터 탭을 떠날 때 시스템 제스처를 돌려주고, 충분히 점검했으면 평가 요청 모먼트로 넘긴다.
    func finishTesting() {
        restoreSystemGestures()
        let testedCount = testedControls.count
        Task { @MainActor in
            ReviewPromptManager.shared.testerDidFinish(testedControls: testedCount)
        }
    }

    // MARK: - 버튼 상태 업데이트 함수
    
    private func updateFaceButtonState(button: FaceButton, pressed: Bool) {
        switch button {
        case .a:
            buttonA = pressed
        case .b:
            buttonB = pressed
        case .x:
            buttonX = pressed
        case .y:
            buttonY = pressed
        }
    }
    
    private func updateShoulderButtonState(button: ShoulderButton, pressed: Bool) {
        switch button {
        case .l1:
            buttonL1 = pressed
        case .r1:
            buttonR1 = pressed
        }
    }
    
    private func updateTriggerValue(button: TriggerButton, value: Float) {
        switch button {
        case .l2:
            triggerL2 = value
        case .r2:
            triggerR2 = value
        }
    }
    
    private func updateAuxiliaryButtonState(button: AuxiliaryButton, pressed: Bool) {
        switch button {
        case .options:
            buttonOptions = pressed
        case .menu:
            buttonMenu = pressed
        case .home:
            buttonHome = pressed
        }
    }
    
    private func resetAllButtonStates() {
        // 버튼 초기화
        buttonA = false
        buttonB = false
        buttonX = false
        buttonY = false
        buttonL1 = false
        buttonR1 = false
        triggerL2 = 0.0
        triggerR2 = 0.0
        dpadX = 0.0
        dpadY = 0.0
        leftStickX = 0.0
        leftStickY = 0.0
        rightStickX = 0.0
        rightStickY = 0.0
        buttonL3 = false
        buttonR3 = false
        touchPrimary = nil
        touchSecondary = nil
        touchpadPressed = false
        buttonOptions = false
        buttonMenu = false
        buttonHome = false
    }
}

// MARK: GameControllerDelegate Method
extension TesterModel: GameControllerDelegate {
    func didConnectedController() {
        isConnected = true
        if let controller = manager.getControlelrInfo() {
            vendorName = controller.vendorName
            batteryLevel = controller.batteryLevel
            hasBatteryInfo = !(controller.batteryState == .unknown && controller.batteryLevel == 0)
            layout = controller.layout
        }
    }
    
    func didDisConnectedController() {
        isConnected = false
        resetAllButtonStates()
    }
}

// MARK: ControllerInputDelegate Method
extension TesterModel: ControllerInputDelegate {
    func didUpdateControllerInput(input: ControllerInput) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if let control = input.testedControl { self.testedControls.insert(control) }
            
            switch input {
            case .faceButton(let button, let pressed):
                self.updateFaceButtonState(button: button, pressed: pressed)
                
            case .shoulder(let button, let pressed):
                self.updateShoulderButtonState(button: button, pressed: pressed)
                
            case .trigger(let button, let value):
                self.updateTriggerValue(button: button, value: value)
                
            case .dpad(let x, let y):
                self.dpadX = x
                self.dpadY = y
                
            case .thumbstick(let x, let y, let isLeft):
                if isLeft {
                    self.leftStickX = x
                    self.leftStickY = y
                } else {
                    self.rightStickX = x
                    self.rightStickY = y
                }
                
            case .thumbstickButton(let isLeft, let pressed):
                if isLeft {
                    self.buttonL3 = pressed
                } else {
                    self.buttonR3 = pressed
                }

            case .touchpad(let x, let y, let isPrimary):
                let point = x == 0 && y == 0 ? nil : CGPoint(x: CGFloat(x), y: CGFloat(y))
                if isPrimary {
                    self.touchPrimary = point
                } else {
                    self.touchSecondary = point
                }

            case .touchpadButton(let pressed):
                self.touchpadPressed = pressed

            case .auxiliary(let button, let pressed):
                self.updateAuxiliaryButtonState(button: button, pressed: pressed)
            }
        }
    }
}
