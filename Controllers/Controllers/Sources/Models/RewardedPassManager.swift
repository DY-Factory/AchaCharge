//
//  RewardedPassManager.swift
//  Controllers
//
//  보상형 광고를 끝까지 보면 일정 시간 동안 프리미엄 기능(백그라운드 충전 알림, Live Activity)을 열어 준다.
//  광고를 요청하기 전의 동의·ATT는 AdConsentManager가 맡는다.
//

import UIKit
import GoogleMobileAds

/// 유료 기능을 쓸 수 있는지. 평생 구매·활성 구독 또는 광고 이용권이 남아 있으면 true
enum PremiumAccess {
    static var isActive: Bool {
        StoreKitManager.shared.isSubscribed || RewardedPassManager.isPassActive
    }
}

extension Notification.Name {
    /// 구매·복원·광고 이용권으로 유료 기능이 새로 열렸을 때
    static let proPassGranted = Notification.Name("proPassGranted")
}

final class RewardedPassManager: NSObject {

    enum Outcome {
        /// 광고를 끝까지 봐서 이용권을 받음
        case rewarded
        /// 보상 전에 광고를 닫음
        case dismissedEarly
        /// 동의 거부, 광고 없음(no fill), 네트워크 오류 등으로 광고를 보여 주지 못함
        case unavailable
        /// 이용권 횟수를 다 씀
        case exhausted
    }

    static let shared = RewardedPassManager()

    /// 광고 1회 시청으로 주는 이용 시간
    static let passDuration: TimeInterval = 60 * 60
    /// 기기당 받을 수 있는 이용권 총 횟수. 1.5.1 이전에 받은 이용권은 세지 않는다.
    static let maxPassCount = 5

    #if DEBUG
    /// Google 테스트 보상형 광고 단위. 개발 중에는 실제 광고 단위를 쓰지 않는다.
    private let adUnitID = "ca-app-pub-3940256099942544/1712485313"
    #else
    /// AdMob '아차 충전 !' 앱의 pro_pass_rewarded 광고 단위
    private let adUnitID = "ca-app-pub-7469152743628808/7469653173"
    #endif

    private var presentedAd: RewardedAd?
    private var didEarnReward = false
    private var dismissContinuation: CheckedContinuation<Outcome, Never>?

    /// 광고를 불러오거나 보여 주는 동안 true. 이때는 Pro 팝업을 띄우지 않는다.
    private(set) var isShowingAd = false

    private override init() {
        super.init()
    }
}

// MARK: - Pass
extension RewardedPassManager {
    /// 이용권 만료 시각. 이용권을 받은 적이 없으면 nil
    static var passExpirationDate: Date? {
        UserDefaults.standard.object(forKey: StringKey.PRO_PASS_EXPIRATION) as? Date
    }

    static var isPassActive: Bool {
        guard let expiration = passExpirationDate else { return false }
        return expiration > Date()
    }

    /// 예: "1시간", "1 hour", "1時間"
    static var passDurationText: String {
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .full
        formatter.allowedUnits = [.hour, .minute]
        return formatter.string(from: passDuration) ?? ""
    }

    /// 남은 이용권 횟수
    static var remainingPassCount: Int {
        max(0, maxPassCount - PassCountStore.usedCount)
    }

    /// 광고로 이용권을 더 받을 수 있으면 true
    static var canEarnPass: Bool {
        remainingPassCount > 0
    }

    /// 광고 버튼 아래에 보여 줄 남은 횟수. 예: "무료 체험 3회 남음"
    static var remainingPassText: String {
        "Pro Pass Remaining %@".localized(with: ["\(remainingPassCount)"])
    }

    private func grantPass() {
        PassCountStore.usedCount += 1
        let expiration = Date().addingTimeInterval(Self.passDuration)
        UserDefaults.standard.set(expiration, forKey: StringKey.PRO_PASS_EXPIRATION)
        NotificationCenter.default.post(name: .proPassGranted, object: nil)
    }
}

// MARK: - Pass Count (Keychain)
/// 받은 이용권 횟수를 키체인에 둔다. 앱을 지웠다 다시 깔아도 남아서 횟수를 다시 채울 수 없다.
/// 기기 초기화나 새 기기 복원에서는 지워질 수 있다.
enum PassCountStore {
    private static let service = "com.arex.achaCharge.rewardedPass"
    private static let account = "usedCount"

    static var usedCount: Int {
        get {
            var query = baseQuery
            query[kSecReturnData as String] = true
            query[kSecMatchLimit as String] = kSecMatchLimitOne
            var result: AnyObject?
            guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
                  let data = result as? Data,
                  let text = String(data: data, encoding: .utf8) else { return 0 }
            return Int(text) ?? 0
        }
        set {
            let data = Data(String(newValue).utf8)
            let status = SecItemUpdate(baseQuery as CFDictionary, [kSecValueData as String: data] as CFDictionary)
            if status == errSecItemNotFound {
                var query = baseQuery
                query[kSecValueData as String] = data
                query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
                SecItemAdd(query as CFDictionary, nil)
            }
        }
    }

    #if DEBUG
    static func reset() {
        SecItemDelete(baseQuery as CFDictionary)
    }
    #endif

    private static var baseQuery: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }
}

// MARK: - Rewarded Ad
extension RewardedPassManager {
    /// 동의·ATT를 거쳐 광고를 불러와 보여 준다. 끝까지 보면 이용권을 저장한다.
    @MainActor
    func showRewardedAd(from viewController: UIViewController) async -> Outcome {
        guard !PremiumAccess.isActive, !isShowingAd else { return .unavailable }
        guard Self.canEarnPass else { return .exhausted }
        isShowingAd = true
        defer { isShowingAd = false }
        guard await AdConsentManager.shared.prepare(from: viewController) else { return .unavailable }

        let ad: RewardedAd
        do {
            ad = try await RewardedAd.load(with: adUnitID, request: Request())
        } catch {
            NSLog("보상형 광고 로드 실패: \(error.localizedDescription)")
            return .unavailable
        }

        let outcome = await present(ad, from: viewController)
        if outcome == .rewarded {
            grantPass()
        }
        return outcome
    }

    /// 로딩 인디케이터와 결과 안내창까지 포함해 보상형 광고 흐름을 한 번에 실행한다.
    @MainActor
    func presentRewardedAdFlow(from viewController: UIViewController? = UIApplication.topViewController(),
                               completion: ((Outcome) -> Void)? = nil) {
        guard let presenter = viewController else { return }
        let indicatorView = UIActivityIndicatorView(style: .large)
        indicatorView.color = .white
        indicatorView.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        if let window = presenter.view.window {
            indicatorView.frame = window.bounds
            indicatorView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            window.addSubview(indicatorView)
        }
        indicatorView.startAnimating()

        Task {
            let outcome = await showRewardedAd(from: presenter)
            indicatorView.removeFromSuperview()
            let alert = UIAlertController(title: nil, message: outcome.message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Ok!".localized, style: .default) { _ in
                // 횟수를 다 쓴 사용자는 구매 화면으로 보낸다.
                if outcome == .exhausted {
                    IAPOnboardingViewController.present(from: presenter)
                }
                completion?(outcome)
            })
            presenter.present(alert, animated: true)
        }
    }

    @MainActor
    private func present(_ ad: RewardedAd, from viewController: UIViewController) async -> Outcome {
        await withCheckedContinuation { continuation in
            dismissContinuation = continuation
            didEarnReward = false
            presentedAd = ad
            ad.fullScreenContentDelegate = self
            ad.present(from: viewController) { [weak self] in
                self?.didEarnReward = true
            }
        }
    }

    @MainActor
    private func finishPresentation(_ outcome: Outcome) {
        presentedAd = nil
        dismissContinuation?.resume(returning: outcome)
        dismissContinuation = nil
    }
}

// MARK: - FullScreenContentDelegate
extension RewardedPassManager: FullScreenContentDelegate {
    @MainActor
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        finishPresentation(didEarnReward ? .rewarded : .dismissedEarly)
    }

    @MainActor
    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        NSLog("보상형 광고 표시 실패: \(error.localizedDescription)")
        finishPresentation(.unavailable)
    }
}

extension RewardedPassManager.Outcome {
    /// 결과를 사용자에게 알리는 문구
    var message: String {
        switch self {
        case .rewarded:
            return "Pro Pass Granted %@".localized(with: [RewardedPassManager.passDurationText])
        case .dismissedEarly:
            return "Ad Not Completed".localized
        case .unavailable:
            return "Ad Not Available".localized
        case .exhausted:
            return "Pro Pass Exhausted".localized
        }
    }
}
