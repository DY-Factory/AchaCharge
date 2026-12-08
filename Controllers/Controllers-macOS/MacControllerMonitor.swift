import Foundation
import Combine
import GameController
import ServiceManagement
import ControllerKit

@MainActor
final class MacControllerMonitor: ObservableObject {
    @Published private(set) var isConnected: Bool = false
    @Published private(set) var vendorName: String = ""
    @Published private(set) var batteryLevel: Float = 0.0
    @Published private(set) var isCharging: Bool = false
    @Published private(set) var hasBatteryInfo: Bool = true
    @Published private(set) var lastUpdated: Date?

    @Published var notifyOnConnect: Bool {
        didSet { defaults.set(notifyOnConnect, forKey: Keys.notifyOnConnect) }
    }
    @Published var notifyOnLowBattery: Bool {
        didSet { defaults.set(notifyOnLowBattery, forKey: Keys.notifyOnLowBattery) }
    }
    @Published var notifyOnDisconnect: Bool {
        didSet { defaults.set(notifyOnDisconnect, forKey: Keys.notifyOnDisconnect) }
    }
    @Published var batteryThreshold: Int {
        didSet {
            defaults.set(batteryThreshold, forKey: Keys.batteryThreshold)
            didSendLowBatteryAlert = false
            evaluateLowBatteryAlertIfNeeded()
        }
    }
    @Published private(set) var launchAtLogin: Bool = false

    var batteryPercent: Int {
        max(0, min(100, Int((batteryLevel * 100).rounded())))
    }

    var menuBarSymbolName: String {
        guard isConnected else { return "gamecontroller" }
        if isCharging { return "bolt.fill" }
        return "gamecontroller.fill"
    }

    var menuBarPercentText: String? {
        guard isConnected, hasBatteryInfo else { return nil }
        return "\(batteryPercent)%"
    }

    private let manager = GameControllerManager.shared
    private let notifications = MacNotificationManager.shared
    private let defaults = UserDefaults.standard
    private var pollTimer: Timer?
    private var didSendLowBatteryAlert = false
    private var lastVendorName: String = ""

    private enum Keys {
        static let notifyOnConnect = "mac.notifyOnConnect"
        static let notifyOnLowBattery = "mac.notifyOnLowBattery"
        static let notifyOnDisconnect = "mac.notifyOnDisconnect"
        static let batteryThreshold = "mac.batteryThreshold"
    }

    init() {
        defaults.register(defaults: [
            Keys.notifyOnConnect: true,
            Keys.notifyOnLowBattery: true,
            Keys.notifyOnDisconnect: false,
            Keys.batteryThreshold: 20
        ])
        notifyOnConnect = defaults.bool(forKey: Keys.notifyOnConnect)
        notifyOnLowBattery = defaults.bool(forKey: Keys.notifyOnLowBattery)
        notifyOnDisconnect = defaults.bool(forKey: Keys.notifyOnDisconnect)
        let savedThreshold = defaults.integer(forKey: Keys.batteryThreshold)
        batteryThreshold = [10, 20, 30, 50].contains(savedThreshold) ? savedThreshold : 20

        GCController.shouldMonitorBackgroundEvents = true
        manager.addDelegate(self)
        refreshLaunchAtLoginStatus()

        // 이미 연결된 컨트롤러가 있으면 시작 직후 상태를 읽는다.
        refreshControllerInfo(isInitialLoad: true)
        startPolling()
    }

    #if DEBUG
    static func snapshotMock(connected: Bool, vendorName: String = "DualSense Wireless Controller", batteryLevel: Float = 0.72, isCharging: Bool = false) -> MacControllerMonitor {
        let m = MacControllerMonitor()
        m.pollTimer?.invalidate()
        m.isConnected = connected
        m.vendorName = connected ? vendorName : ""
        m.batteryLevel = connected ? batteryLevel : 0
        m.isCharging = connected ? isCharging : false
        m.hasBatteryInfo = true
        m.notifyOnConnect = true
        m.notifyOnLowBattery = true
        m.notifyOnDisconnect = false
        m.batteryThreshold = 20
        m.launchAtLogin = true
        return m
    }
    #endif

    deinit {
        pollTimer?.invalidate()
    }

    func refreshControllerInfo(isInitialLoad: Bool = false) {
        guard let info = manager.getControlelrInfo() else {
            isConnected = false
            batteryLevel = 0.0
            isCharging = false
            hasBatteryInfo = true
            vendorName = ""
            didSendLowBatteryAlert = false
            return
        }

        isConnected = true
        vendorName = info.vendorName
        lastVendorName = info.vendorName
        batteryLevel = info.batteryLevel
        isCharging = info.batteryState == .charging
        hasBatteryInfo = !(info.batteryState == .unknown && info.batteryLevel == 0)
        lastUpdated = Date()

        // 충전이 시작되거나 기준값보다 5% 이상 회복되면 다음 저전력 구간에서 다시 알릴 수 있도록 리셋한다.
        if isCharging || batteryPercent > batteryThreshold + 5 {
            didSendLowBatteryAlert = false
        }

        if !isInitialLoad {
            evaluateLowBatteryAlertIfNeeded()
        }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("로그인 시 자동 실행 설정 실패: \(error.localizedDescription)")
        }
        refreshLaunchAtLoginStatus()
    }

    func refreshLaunchAtLoginStatus() {
        launchAtLogin = (SMAppService.mainApp.status == .enabled)
    }

    private func startPolling() {
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshControllerInfo()
            }
        }
    }

    private func evaluateLowBatteryAlertIfNeeded() {
        guard isConnected,
              notifyOnLowBattery,
              hasBatteryInfo,
              !isCharging,
              !didSendLowBatteryAlert,
              batteryPercent <= batteryThreshold else { return }

        didSendLowBatteryAlert = true
        notifications.sendLowBatteryNotification(
            vendorName: vendorName,
            batteryPercent: batteryPercent,
            threshold: batteryThreshold
        )
    }
}

extension MacControllerMonitor: GameControllerDelegate {
    nonisolated func didConnectedController() {
        Task { @MainActor in
            self.didSendLowBatteryAlert = false
            self.refreshControllerInfo(isInitialLoad: true)
            guard self.isConnected else { return }
            if self.notifyOnConnect {
                self.notifications.sendConnectedNotification(
                    vendorName: self.vendorName,
                    batteryPercent: self.batteryPercent,
                    isCharging: self.isCharging,
                    hasBatteryInfo: self.hasBatteryInfo
                )
            }
            self.evaluateLowBatteryAlertIfNeeded()
        }
    }

    nonisolated func didDisConnectedController() {
        Task { @MainActor in
            let previousVendor = self.lastVendorName.isEmpty
                ? (MacCopy.isKorean ? "게임 컨트롤러" : "Game Controller")
                : self.lastVendorName
            self.refreshControllerInfo(isInitialLoad: true)
            if !self.isConnected && self.notifyOnDisconnect {
                self.notifications.sendDisconnectedNotification(vendorName: previousVendor)
            }
        }
    }
}
