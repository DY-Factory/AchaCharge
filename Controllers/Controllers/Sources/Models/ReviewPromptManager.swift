//
//  ReviewPromptManager.swift
//  Controllers
//
//  긍정 모먼트(테스터 점검 완료 · 2회차 이후 배터리 조회 성공)에서만 시스템 평가 요청을 띄운다.
//  자동 요청 뒤 60일, 사용자가 직접 평가하러 간 뒤 365일 동안은 다시 묻지 않는다.
//

import UIKit
import StoreKit

/// 긍정 모먼트에서만 시스템 평가 요청을 띄운다.
/// 리뷰 보상, 사전 질문("앱이 마음에 드세요?"), 커스텀 별점 UI는 쓰지 않는다. (App Review 5.6.1, 3.2.2)
@MainActor
final class ReviewPromptManager {
    static let shared = ReviewPromptManager()

    enum Moment: String {
        /// 테스터에서 서로 다른 입력을 충분히 눌러 본 뒤 탭을 떠남
        case testerFinished
        /// 2회차 이후 연결에서 배터리 값을 정상으로 받음
        case batteryChecked
    }

    static let appStoreID = "6450749898"
    /// 자동 요청 뒤 다음 자동 요청까지. 실제 표시는 Apple이 365일 3회로 다시 거른다.
    static let cooldown: TimeInterval = 60 * 24 * 60 * 60
    /// 사용자가 직접 평가 화면으로 간 뒤에는 1년 동안 자동 요청하지 않는다.
    static let manualCooldown: TimeInterval = 365 * 24 * 60 * 60
    /// 테스터 한 번 방문에서 이만큼 서로 다른 입력을 쓰면 '점검 완료'로 본다.
    static let testedControlsNeeded = 6

    /// 이번 실행에서 배터리 정보를 주지 않는 컨트롤러를 봤으면 묻지 않는다. 앱이 '안 되는' 순간이다.
    var sawUnsupportedController = false
    private var isRequesting = false

    private init() {}

    private var nextAllowedDate: Date? {
        get { UserDefaults.standard.object(forKey: StringKey.REVIEW_NEXT_ALLOWED_DATE) as? Date }
        set { UserDefaults.standard.set(newValue, forKey: StringKey.REVIEW_NEXT_ALLOWED_DATE) }
    }

    /// 이번 실행이 평가 요청 차례면 true. 이 값이 true인 실행에서는 Pro 팝업을 띄우지 않는다.
    var isDue: Bool {
        !sawUnsupportedController && (nextAllowedDate ?? .distantPast) <= Date()
    }

    func testerDidFinish(testedControls: Int) {
        guard testedControls >= Self.testedControlsNeeded else { return }
        record(.testerFinished, delay: 1)
    }

    /// 모먼트 `seconds`초 뒤부터, 띄울 수 있을 때까지 최대 30초 기다린다.
    /// 끝내 못 띄우면 소비하지 않고 다음 모먼트에서 다시 시도한다.
    func record(_ moment: Moment, delay seconds: UInt64 = 3) {
        #if DEBUG
        if ScreenshotFixture.isEnabled && !UserDefaults.standard.bool(forKey: "ACReviewTest") { return }
        #endif
        guard isDue, !isRequesting else { return }
        isRequesting = true
        Task {
            defer { isRequesting = false }
            try? await Task.sleep(nanoseconds: seconds * 1_000_000_000)
            for _ in 0..<60 {
                if isDue, let scene = Self.presentableScene() {
                    nextAllowedDate = Date().addingTimeInterval(Self.cooldown)
                    NSLog("Review requested (moment: \(moment.rawValue))")
                    if #available(iOS 16.0, *) {
                        AppStore.requestReview(in: scene)
                    } else {
                        SKStoreReviewController.requestReview(in: scene)
                    }
                    return
                }
                try? await Task.sleep(nanoseconds: 500_000_000)
            }
            NSLog("Review request skipped (moment: \(moment.rawValue))")
        }
    }

    /// 설정의 '앱 평가하기'. 시스템 API가 아니라 App Store 리뷰 작성 화면으로 보낸다. (API는 버튼으로 부르면 안 됨)
    func openWriteReview() {
        nextAllowedDate = Date().addingTimeInterval(Self.manualCooldown)
        let path = "app/id\(Self.appStoreID)?action=write-review"
        guard let appURL = URL(string: "itms-apps://itunes.apple.com/\(path)"),
              let webURL = URL(string: "https://apps.apple.com/\(path)") else { return }
        UIApplication.shared.open(appURL) { opened in
            if !opened { UIApplication.shared.open(webURL) }
        }
    }

    /// 앱이 활성 상태이고 시작 흐름·광고·모달이 없을 때만 평가를 띄울 화면을 돌려준다.
    private static func presentableScene() -> UIWindowScene? {
        guard ProPromotionManager.shared.isLaunchFlowFinished,
              !RewardedPassManager.shared.isShowingAd,
              UIApplication.shared.applicationState == .active,
              let topViewController = UIApplication.topViewController(),
              topViewController.presentingViewController == nil else { return nil }
        return topViewController.view.window?.windowScene
    }
}
