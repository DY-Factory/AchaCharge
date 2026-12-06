//
//  ControllerInput+Tested.swift
//  ControllerKit
//

extension ControllerInput {
    /// 테스터 '점검 완료' 판단용. 확실히 누르거나 끝까지 민 입력만 컨트롤 이름을 돌려준다.
    /// switch가 exhaustive라 ControllerInput에 case가 늘면 컴파일 에러로 알 수 있다.
    public var testedControl: String? {
        switch self {
        case let .faceButton(button, pressed): return pressed ? "face.\(button.rawValue)" : nil
        case let .shoulder(button, pressed): return pressed ? "shoulder.\(button.rawValue)" : nil
        case let .trigger(button, value): return value >= 0.5 ? "trigger.\(button.rawValue)" : nil
        case let .dpad(x, y): return x != 0 || y != 0 ? "dpad" : nil
        case let .thumbstick(x, y, isLeft): return x * x + y * y >= 0.25 ? (isLeft ? "stick.left" : "stick.right") : nil
        case let .thumbstickButton(isLeft, pressed): return pressed ? (isLeft ? "l3" : "r3") : nil
        case let .touchpad(x, y, _): return x != 0 || y != 0 ? "touchpad" : nil
        case let .touchpadButton(pressed): return pressed ? "touchpad.click" : nil
        case let .auxiliary(button, pressed): return pressed ? "aux.\(button.rawValue)" : nil
        }
    }
}
