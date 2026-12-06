//
//  LiveActivityManager.swift
//  Controllers
//
//  ActivityKit 을 래핑해 컨트롤러 배터리 Live Activity 의 시작/갱신/종료와 현재 On/Off 상태를 관리한다.
//  iOS 16.1+ 에서만 동작하며, 그 이하 버전에서는 모든 호출이 무시된다.
//

import Foundation
import UIKit
import ActivityKit

final class LiveActivityManager: ObservableObject {

    enum StartResult: Equatable {
        case started
        case alreadyActive
        case needsPremium
        case disabledInSettings
        case unsupported
        case failed
    }

    static let shared = LiveActivityManager()

    /// 현재 잠금화면·Dynamic Island에 표시 중인 Live Activity가 있으면 true.
    @Published private(set) var isActive: Bool = false
    /// iOS 설정에서 이 앱의 Live Activity가 허용되어 있으면 true.
    @Published private(set) var areActivitiesEnabled: Bool = false

    var isSupported: Bool {
        if #available(iOS 16.1, *) { return true }
        return false
    }

    private var observedActivityIDs = Set<String>()
    private var updatesTask: Task<Void, Never>?

    private init() {
        #if DEBUG
        if ScreenshotFixture.isEnabled {
            isActive = ScreenshotFixture.mockLiveActivity
            areActivitiesEnabled = true
            return
        }
        #endif
        refreshStatus()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        if #available(iOS 16.1, *) {
            observeActivities()
        }
    }

    // MARK: - Public API (버전 무관 진입점)

    /// 현재 시스템의 Live Activity 활성 여부와 설정 허용 상태를 다시 읽는다.
    func refreshStatus() {
        #if DEBUG
        if ScreenshotFixture.isEnabled {
            DispatchQueue.main.async {
                self.isActive = ScreenshotFixture.mockLiveActivity
                self.areActivitiesEnabled = true
            }
            return
        }
        #endif
        if #available(iOS 16.1, *) {
            let active = currentActivity != nil
            let enabled = ActivityAuthorizationInfo().areActivitiesEnabled
            DispatchQueue.main.async {
                self.isActive = active
                self.areActivitiesEnabled = enabled
            }
        } else {
            DispatchQueue.main.async {
                self.isActive = false
                self.areActivitiesEnabled = false
            }
        }
    }

    /// 컨트롤러 연결 시 또는 사용자가 수동으로 Live Activity 를 시작한다. (Pro 사용자 전용)
    @discardableResult
    func start(vendorName: String, batteryLevel: Float, batteryState: Int) -> StartResult {
        #if DEBUG
        if ScreenshotFixture.isEnabled {
            guard PremiumAccess.isActive else { return .needsPremium }
            DispatchQueue.main.async { self.isActive = true }
            return .started
        }
        #endif
        if #available(iOS 16.1, *) {
            return startActivity(vendorName: vendorName, batteryLevel: batteryLevel, batteryState: batteryState)
        }
        return .unsupported
    }

    /// 배터리 정보 변경 시 활성화된 Live Activity 를 갱신한다.
    func update(batteryLevel: Float, batteryState: Int) {
        if #available(iOS 16.1, *) {
            updateActivity(batteryLevel: batteryLevel, batteryState: batteryState)
        }
    }

    /// 컨트롤러 연결 해제 시 또는 사용자가 수동으로 Live Activity 를 종료한다.
    func end() {
        #if DEBUG
        if ScreenshotFixture.isEnabled {
            DispatchQueue.main.async { self.isActive = false }
            return
        }
        #endif
        if #available(iOS 16.1, *) {
            endActivity()
        }
    }

    @objc private func handleDidBecomeActive() {
        refreshStatus()
    }

    // MARK: - ActivityKit 구현 (iOS 16.1+)

    /// 시스템의 Activity 목록을 기준으로 삼아, 앱이 재시작돼도 실행 중인 Activity 를 이어서 사용한다.
    @available(iOS 16.1, *)
    private var currentActivity: Activity<ControllerActivityAttributes>? {
        Activity<ControllerActivityAttributes>.activities.first { $0.activityState == .active }
    }

    @available(iOS 16.1, *)
    private func observeActivities() {
        for activity in Activity<ControllerActivityAttributes>.activities {
            observeState(of: activity)
        }
        updatesTask = Task { [weak self] in
            for await activity in Activity<ControllerActivityAttributes>.activityUpdates {
                self?.observeState(of: activity)
                self?.refreshStatus()
            }
        }
    }

    @available(iOS 16.1, *)
    private func observeState(of activity: Activity<ControllerActivityAttributes>) {
        let id = activity.id
        DispatchQueue.main.async {
            guard !self.observedActivityIDs.contains(id) else { return }
            self.observedActivityIDs.insert(id)
            Task { [weak self] in
                for await state in activity.activityStateUpdates {
                    if state != .active {
                        self?.refreshStatus()
                    }
                }
                self?.refreshStatus()
            }
        }
    }

    @available(iOS 16.1, *)
    private func startActivity(vendorName: String, batteryLevel: Float, batteryState: Int) -> StartResult {
        guard PremiumAccess.isActive else { return .needsPremium }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            refreshStatus()
            return .disabledInSettings
        }

        // 이미 활성화된 Activity 가 있으면 새로 만들지 않고 갱신만 한다.
        if currentActivity != nil {
            updateActivity(batteryLevel: batteryLevel, batteryState: batteryState)
            refreshStatus()
            return .alreadyActive
        }

        let attributes = ControllerActivityAttributes(vendorName: vendorName)
        let contentState = ControllerActivityAttributes.ContentState(
            batteryLevel: batteryLevel,
            batteryState: batteryState
        )

        do {
            let activity: Activity<ControllerActivityAttributes>
            if #available(iOS 16.2, *) {
                activity = try Activity.request(
                    attributes: attributes,
                    content: .init(state: contentState, staleDate: nil)
                )
            } else {
                activity = try Activity.request(
                    attributes: attributes,
                    contentState: contentState
                )
            }
            observeState(of: activity)
            DispatchQueue.main.async {
                self.isActive = true
                self.areActivitiesEnabled = true
            }
            NSLog("LiveActivity 시작: \(vendorName)")
            return .started
        } catch {
            NSLog("LiveActivity 시작 실패: \(error.localizedDescription)")
            refreshStatus()
            return .failed
        }
    }

    @available(iOS 16.1, *)
    private func updateActivity(batteryLevel: Float, batteryState: Int) {
        guard let activity = currentActivity else {
            refreshStatus()
            return
        }
        // 광고 이용권이 끝나면 다음 갱신 때 닫는다.
        guard PremiumAccess.isActive else {
            endActivity()
            return
        }

        let contentState = ControllerActivityAttributes.ContentState(
            batteryLevel: batteryLevel,
            batteryState: batteryState
        )

        Task {
            if #available(iOS 16.2, *) {
                await activity.update(.init(state: contentState, staleDate: nil))
            } else {
                await activity.update(using: contentState)
            }
        }
    }

    @available(iOS 16.1, *)
    private func endActivity() {
        // 이전 실행에서 남은 Activity 까지 모두 종료한다.
        DispatchQueue.main.async { self.isActive = false }
        Task {
            for activity in Activity<ControllerActivityAttributes>.activities {
                await activity.end(dismissalPolicy: .immediate)
            }
            self.refreshStatus()
        }
    }
}
