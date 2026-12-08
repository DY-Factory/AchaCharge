import Foundation
import AppKit
import UserNotifications

@MainActor
final class MacNotificationManager: NSObject, ObservableObject {
    static let shared = MacNotificationManager()

    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    @Published private(set) var lastStatusNote: String?

    private let center = UNUserNotificationCenter.current()

    private override init() {
        super.init()
    }

    func configure() {
        center.delegate = self
        Task {
            await refreshAuthorizationStatus()
            if authorizationStatus == .notDetermined {
                await requestAuthorization()
            }
        }
    }

    func refreshAuthorizationStatus() async {
        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        NSApp.activate(ignoringOtherApps: true)
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await refreshAuthorizationStatus()
            lastStatusNote = granted
                ? (MacCopy.isKorean ? "알림 권한이 허용되었어요." : "Notifications allowed.")
                : (MacCopy.isKorean ? "알림 권한이 거부되었어요. 시스템 설정에서 켜 주세요." : "Notifications denied. Enable them in System Settings.")
            return granted
        } catch {
            NSLog("macOS 알림 권한 요청 실패: \(error.localizedDescription)")
            lastStatusNote = error.localizedDescription
            await refreshAuthorizationStatus()
            return false
        }
    }

    func sendConnectedNotification(vendorName: String, batteryPercent: Int, isCharging: Bool, hasBatteryInfo: Bool) {
        let title = MacCopy.isKorean
            ? "\(vendorName) 연결됨"
            : "\(vendorName) Connected"
        let body: String
        if !hasBatteryInfo {
            body = MacCopy.isKorean
                ? "컨트롤러가 연결되었어요. (배터리 정보 미지원)"
                : "Your controller is connected. (Battery level unavailable)"
        } else if isCharging {
            body = MacCopy.isKorean
                ? "현재 배터리 \(batteryPercent)% · 충전 중이에요."
                : "Battery at \(batteryPercent)% · Charging."
        } else {
            body = MacCopy.isKorean
                ? "현재 배터리 \(batteryPercent)%입니다."
                : "Current battery level is \(batteryPercent)%."
        }
        post(identifier: "acha.mac.connected", title: title, body: body)
    }

    func sendLowBatteryNotification(vendorName: String, batteryPercent: Int, threshold: Int) {
        let title = MacCopy.isKorean
            ? "컨트롤러 충전이 필요해요!"
            : "Controller Battery Low!"
        let body = MacCopy.isKorean
            ? "\(vendorName) 배터리가 \(batteryPercent)%입니다. (알림 기준 \(threshold)%)"
            : "\(vendorName) is at \(batteryPercent)% (Alert threshold: \(threshold)%)."
        post(identifier: "acha.mac.lowbattery", title: title, body: body)
    }

    func sendDisconnectedNotification(vendorName: String) {
        let title = MacCopy.isKorean
            ? "\(vendorName) 연결 해제됨"
            : "\(vendorName) Disconnected"
        let body = MacCopy.isKorean
            ? "컨트롤러 연결이 끊어졌어요."
            : "Your controller was disconnected."
        post(identifier: "acha.mac.disconnected", title: title, body: body)
    }

    func sendTestNotification() {
        Task {
            await refreshAuthorizationStatus()
            if authorizationStatus == .notDetermined {
                let granted = await requestAuthorization()
                guard granted else { return }
            } else if authorizationStatus == .denied {
                openSystemNotificationSettings()
                return
            }
            let title = MacCopy.isKorean
                ? "아차 충전 ! 알림 테스트"
                : "Ah Charge! Test Alert"
            let body = MacCopy.isKorean
                ? "컨트롤러가 연결되거나 배터리가 부족하면 이렇게 우측 상단으로 알려 드려요."
                : "You'll get top-right notifications like this when your controller connects or runs low."
            post(identifier: "acha.mac.test.\(UUID().uuidString)", title: title, body: body)
        }
    }

    func openSystemNotificationSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    private func post(identifier: String, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.interruptionLevel = .active

        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        center.add(request) { [weak self] error in
            Task { @MainActor in
                if let error {
                    NSLog("macOS 로컬 알림 발송 실패: \(error.localizedDescription)")
                    self?.lastStatusNote = error.localizedDescription
                } else {
                    self?.lastStatusNote = MacCopy.isKorean ? "알림을 보냈어요." : "Notification sent."
                }
            }
        }
    }
}

extension MacNotificationManager: UNUserNotificationCenterDelegate {
    /// 메뉴 막대 팝오버가 열려 있거나 앱이 활성화된 상태에서도 우측 상단 배너 + 알림음("띵!")을 표시한다.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .list])
    }
}

enum MacCopy {
    #if DEBUG
    static var forceKorean: Bool?
    #endif

    static var isKorean: Bool {
        #if DEBUG
        if let forceKorean { return forceKorean }
        #endif
        return Locale.preferredLanguages.first?.hasPrefix("ko") == true
    }
}
