//
//  SceneDelegate.swift
//  Controllers
//
//  Created by 강동영 on 2023/05/29.
//

import UIKit
import SwiftUI
import BackgroundTasks

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?
    private var launchTask: Task<Void, Never>?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        
        guard let windowScene = (scene as? UIWindowScene) else { return }
        window = UIWindow(windowScene: windowScene)
        window?.windowScene = windowScene
        let rootView = UIHostingController(rootView: MainTabView())
        rootView.view.backgroundColor = UIColor(named: "AppBackground")
        window?.backgroundColor = UIColor(named: "AppBackground")
        window?.rootViewController = rootView
        window?.makeKeyAndVisible()
    }

    func sceneDidDisconnect(_ scene: UIScene) {}

    func sceneDidBecomeActive(_ scene: UIScene) {
        #if DEBUG
        // 스크린샷을 찍을 때는 Pro 팝업을 모두 건너뛴다.
        if ScreenshotFixture.isEnabled {
            presentScreenshotPaywallIfNeeded()
            return
        }
        #endif
        if launchTask == nil {
            launchTask = Task { await runLaunchFlow() }
        }
        ExperimentAnalytics.shared.flush()
        Task {
            if ProPromotionManager.shared.isLaunchFlowFinished {
                await StoreKitManager.shared.refreshSubscriptionStatus()
            } else {
                await launchTask?.value
            }
            // 구독이 끝났거나 광고 이용권이 만료됐으면 남아 있는 Live Activity 를 닫는다.
            if !PremiumAccess.isActive {
                LiveActivityManager.shared.end()
            }
            ProPromotionManager.shared.presentIfNeeded()
        }
    }

    func sceneWillResignActive(_ scene: UIScene) {}

    func sceneWillEnterForeground(_ scene: UIScene) {}

    func sceneDidEnterBackground(_ scene: UIScene) {
        print(#function, "isPremiumActive:", PremiumAccess.isActive)
        if PremiumAccess.isActive {
            let appDeleagate = UIApplication.shared.delegate as! AppDelegate
            appDeleagate.scheduleAppRefresh()
        }
        print(#function)
    }
}

// MARK: - Launch Flow
extension SceneDelegate {
    private func runLaunchFlow() async {
        let appDelegate = UIApplication.shared.delegate as? AppDelegate
        await appDelegate?.notificationAuthorizationTask?.value
        await StoreKitManager.shared.refreshSubscriptionStatus()
        ProPromotionManager.shared.isLaunchFlowFinished = true
    }
}


#if DEBUG
// MARK: - Screenshot Fixture
extension SceneDelegate {
    /// `-ACPaywall YES` 로 실행하면 구매 화면을 한 번 띄운다.
    private func presentScreenshotPaywallIfNeeded() {
        guard ScreenshotFixture.showsPaywall,
              launchTask == nil,
              let rootViewController = window?.rootViewController else { return }
        launchTask = Task {}
        let onboardingVC = IAPOnboardingViewController()
        onboardingVC.modalPresentationStyle = .overFullScreen
        rootViewController.present(onboardingVC, animated: false)
    }
}
#endif
