//
//  ControllerModel.swift
//  Controllers
//
//  Created by 강동영 on 5/10/25.
//

import SwiftUI
import ControllerKit

final class ControllerModel: ObservableObject {
    @Published var isConnected: Bool = false {
        didSet {
            UserDefaults.shared.setValue(isConnected, forKey: StringKey.CONTROLLER_CONNECTED)
        }
    }
    @Published var batteryLevel: Float = 0.0
    @Published var vendorName: String = ""
    @Published var isCharging: Bool = false
    /// 상태 unknown·잔량 0이면 배터리 정보를 주지 않는 컨트롤러다. (시뮬레이터 가상 Gamepad, 일부 비공식 컨트롤러)
    @Published var hasBatteryInfo: Bool = true
    
    private let manager = GameControllerManager.shared
    
    init() {
        UserDefaults.shared.setValue(false, forKey: StringKey.CONTROLLER_CONNECTED)
        addControllerObservers()
        #if DEBUG
        applyScreenshotFixture()
        // -ACReviewTest YES: 쿨다운을 지우고 배터리 조회 모먼트를 한 번 흉내 내 평가 요청 경로를 탄다.
        if UserDefaults.standard.bool(forKey: "ACReviewTest") {
            UserDefaults.standard.removeObject(forKey: StringKey.REVIEW_NEXT_ALLOWED_DATE)
            Task { @MainActor in ReviewPromptManager.shared.record(.batteryChecked) }
        }
        #endif
    }
    
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Life Cycle
    public func updateControllerInfo() {
        #if DEBUG
        // 스크린샷 모드에서는 실행 인자 상태를 실제 조회로 덮어쓰지 않는다.
        if ScreenshotFixture.isEnabled { return }
        #endif
        guard let info = manager.getControlelrInfo() else {
            WidgetSharedState.save(isConnected: false)
            batteryLevel = 0.0
            isCharging = false
            return
        }

        NSLog("batteryLevel: \(info.batteryLevel)")
        vendorName = info.vendorName
        batteryLevel = info.batteryLevel
        isCharging = info.batteryState == .charging
        hasBatteryInfo = !(info.batteryState == .unknown && info.batteryLevel == 0)
        WidgetSharedState.save(isConnected: true, batteryLevel: info.batteryLevel,
                               batteryState: info.batteryState.rawValue, vendorName: info.vendorName)

        // 활성화된 Live Activity 가 있으면 배터리 정보를 갱신한다.
        LiveActivityManager.shared.update(batteryLevel: info.batteryLevel,
                                          batteryState: info.batteryState.rawValue)
    }
}

// MARK: - Live Activity
extension ControllerModel {
    /// 컨트롤러 연결 시 또는 사용자가 수동으로 배터리 Live Activity 를 시작한다. (구독자·광고 이용권 사용자 전용)
    @discardableResult
    func startLiveActivity() -> LiveActivityManager.StartResult {
        #if DEBUG
        if ScreenshotFixture.isEnabled {
            guard isConnected else { return .failed }
            return LiveActivityManager.shared.start(vendorName: vendorName,
                                                    batteryLevel: batteryLevel,
                                                    batteryState: isCharging ? 1 : 0)
        }
        #endif
        guard let info = manager.getControlelrInfo() else { return .failed }
        return LiveActivityManager.shared.start(vendorName: info.vendorName,
                                                batteryLevel: info.batteryLevel,
                                                batteryState: info.batteryState.rawValue)
    }

    /// 현재 실행 중인 Live Activity 를 종료한다.
    func stopLiveActivity() {
        LiveActivityManager.shared.end()
    }
}

extension ControllerModel {
    private func addControllerObservers() {
        #if DEBUG
        // 스크린샷 모드에서는 시뮬레이터가 넘겨주는 가상 컨트롤러("Gamepad")를 무시하고 실행 인자 상태만 보여 준다.
        if ScreenshotFixture.isEnabled { return }
        #endif
        manager.addDelegate(self)
        // 컨트롤러가 연결된 채로 광고 이용권을 받으면 바로 Live Activity 를 띄운다.
        NotificationCenter.default.addObserver(forName: .proPassGranted, object: nil, queue: .main) { [weak self] _ in
            guard self?.isConnected == true else { return }
            self?.startLiveActivity()
        }
    }
}

// MARK: - GameControllerDelegate Method
extension ControllerModel: GameControllerDelegate {
    func didConnectedController() {
        #if DEBUG
        // 시뮬레이터가 알리는 가상 컨트롤러 대신 스크린샷용 모의 상태를 유지한다.
        if ScreenshotFixture.isEnabled { return }
        #endif
        isConnected = true
        updateControllerInfo()
        startLiveActivity()
        // updateControllerInfo()가 먼저 돌아 hasBatteryInfo가 정해진 뒤 연결 횟수를 센다.
        let defaults = UserDefaults.standard
        let count = defaults.integer(forKey: StringKey.CONTROLLER_CONNECT_COUNT) + 1
        defaults.set(count, forKey: StringKey.CONTROLLER_CONNECT_COUNT)
        let hasBatteryInfo = self.hasBatteryInfo
        Task { @MainActor in
            let review = ReviewPromptManager.shared
            // 배터리 정보가 없는 컨트롤러는 앱이 '안 되는' 순간이라 이번 실행에서는 묻지 않는다.
            if !hasBatteryInfo { review.sawUnsupportedController = true }
            else if count >= 2 { review.record(.batteryChecked) }
            // 평가 차례(isDue)가 먼저 정해진 뒤, 유료 기능을 쓰지 않는 사용자에게 Pro 소개 팝업을 띄울지 정한다.
            ProPromotionManager.shared.controllerDidConnect(hasBatteryInfo: hasBatteryInfo)
        }
    }

    func didDisConnectedController() {
        isConnected = false
        updateControllerInfo()
        LiveActivityManager.shared.end()
    }
}

#if DEBUG
// MARK: - Screenshot Fixture
extension ControllerModel {
    /// 스크린샷용 실행 인자가 있으면 모의 컨트롤러 상태를 반영한다.
    private func applyScreenshotFixture() {
        guard ScreenshotFixture.isEnabled else { return }
        if let mock = ScreenshotFixture.mockController {
            isConnected = true
            vendorName = mock.vendorName
            batteryLevel = mock.batteryLevel
            isCharging = mock.isCharging
            hasBatteryInfo = mock.hasBatteryInfo
        }
        ScreenshotFixture.writeWidgetState()
    }
}
#endif
