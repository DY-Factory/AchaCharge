//
//  AppDelegate.swift
//  Controllers
//
//  Created by 강동영 on 2023/05/29.
//

import UIKit
import UserNotifications
import BackgroundTasks
import ControllerKit
import SwiftyStoreKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    var orientationLock = UIInterfaceOrientationMask.all
    private(set) var notificationAuthorizationTask: Task<Void, Never>?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        #if DEBUG
        // -ACProPassUsed <n>: 키체인의 광고 이용권 사용 횟수를 n으로 맞춘다(0이면 초기화).
        if let used = UserDefaults.standard.string(forKey: "ACProPassUsed"), let count = Int(used) {
            if count == 0 { PassCountStore.reset() } else { PassCountStore.usedCount = count }
        }
        #endif
        registBackgroundTask()
        StoreKitManager.shared.observeTransactionUpdates()
        // 결제 화면 카드 구성(원격 JSON)은 다음에 여는 결제 화면부터 반영된다.
        Task { await StoreKitManager.shared.paywallConfig.refresh() }
        SwiftyStoreKit.completeTransactions(atomically: true) { purchases in
            for purchase in purchases {
                switch purchase.transaction.transactionState {
                case .purchased, .restored:
                    if purchase.needsFinishTransaction {
                        SwiftyStoreKit.finishTransaction(purchase.transaction)
                    }
                case .failed, .purchasing, .deferred:
                    break
                @unknown default:
                    break
                }
            }
        }
        
        #if DEBUG
        // 스크린샷을 찍을 때는 알림 권한 팝업을 띄우지 않는다.
        if ScreenshotFixture.isEnabled {
            return true
        }
        #endif
        notificationAuthorizationTask = Task {
            await requestNotificationAuthorization()
        }
        
        return true
    }
    
    // MARK: - UISceneSession Lifecycle
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // Called when a new scene session is being created.
        // Use this method to select a configuration to create the new scene with.
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // Called when the user discards a scene session.
        // If any sessions were discarded while the application was not running, this will be called shortly after application:didFinishLaunchingWithOptions.
        // Use this method to release any resources that were specific to the discarded scenes, as they will not return.
    }
    
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        orientationLock
    }
}


// MARK: - Push Notifications Method
extension AppDelegate {
    /// 사용자가 답할 때까지 기다린다. 이미 답했으면 바로 끝난다.
    private func requestNotificationAuthorization() async {
        let center = UNUserNotificationCenter.current()
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            print("Permission granted: \(granted)")
        } catch {
            print(error.localizedDescription)
        }
    }
}


// MARK: - BGTask Method
extension AppDelegate {
    private func registBackgroundTask() {
        // STEP1
        // Register for background app refresh task
        BGTaskScheduler.shared.register(forTaskWithIdentifier: StringKey.BATTERY_IDENTIFIER, using: nil) { task in
            // Perform your background fetch here
            
            print(#function, "isPremiumActive:", PremiumAccess.isActive)
            if PremiumAccess.isActive {
                self.handleAppRefreshTask(task: task as! BGAppRefreshTask)
            } else {
                // 광고 이용권이 끝났거나 구독이 만료됐다. 할 일 없이 바로 끝낸다.
                task.setTaskCompleted(success: true)
            }
        }
    }
    
    private func handleAppRefreshTask(task: BGAppRefreshTask) {
        if PremiumAccess.isActive {
            scheduleAppRefresh()
        }
        let queue = OperationQueue()
        let operation = FetchGameControllerOperation(manager: GameControllerManager.shared)
        
        task.expirationHandler = {
            operation.cancel()
        }

        operation.completionBlock = { [weak operation] in
            let completed = operation?.isCancelled == false
            task.expirationHandler = nil
            task.setTaskCompleted(success: completed)
        }

        queue.addOperation(operation)
    }
    
    // STEP3
    public func scheduleAppRefresh() {
        
        
        let request = BGAppRefreshTaskRequest(identifier: StringKey.BATTERY_IDENTIFIER)
        request.earliestBeginDate = nil
        
        // TEST: e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"com.controller.battery"]
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            print("Could not schedule app refresh: \(error)")
        }
    }
}
