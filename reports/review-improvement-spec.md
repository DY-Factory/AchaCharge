# 리뷰 전환율 개선 구현 스펙 (iOS 우선 + Android 동시 반영)

- 작성: 2026-12-05, Planner1 → 구현: Worker1(Codex)
- 범위: 자동 평가 요청 트리거 재설계 + 설정 화면 "앱 평가하기" 버튼 + 9개 언어 문구 + 테스트
- 하지 않는 것: 리뷰 보상, "앱이 마음에 드세요?" 같은 사전 질문, 커스텀 별점 UI, 피드백 메일 분기, 분석 SDK 추가
- 관련 문서: [domain-moat-draft.md](domain-moat-draft.md) (리뷰·별점 수가 이 앱의 1순위 해자인 이유)

---

## 0. 한 줄 요약

지금은 **"누적 연결 3회째, 버전당 1번"** 에만 묻고, 그 전 1·2회차 실행에는 Pro 팝업이 먼저 뜨며, 사용자가 실행을 2번 남짓 하는 앱이라 대부분 3회차에 도달하지 못한다. 이것을 **"긍정 모먼트(테스터 점검 완료 · 2회차 이후 배터리 조회 성공)에서, 날짜 기반 쿨다운으로"** 바꾸고, 아직 한 번도 안 물어본 사용자에게는 **Pro 팝업보다 평가 요청 기회를 먼저** 준다. 설정 화면에는 사용자가 직접 누르는 "앱 평가하기"를 추가한다.

---

## 1. 현재 문제 진단 (코드 근거)

### 1.1 iOS

| # | 병목 | 근거 |
|---|---|---|
| D1 | **트리거 문턱이 사용 패턴보다 높다.** 누적 연결 3회 이상일 때만 요청한다. 연결 이벤트는 사실상 "패드를 켠 채 앱을 연 횟수"다. 90일 다운로드 17 · 세션 35(사용자당 약 2회, 분석 공유 동의자만 집계) → 대부분 3회차 전에 이탈한다 | `ControllerModel.isReviewRequestDue` (`CONTROLLER_CONNECT_COUNT >= 3`), `ControllerModel.countConnectionAndRequestReview()`; `aso-asis.md` 핵심 지표 |
| D2 | **1·2회차 실행은 Pro 팝업이 먼저 뜬다.** Pro 팝업은 "앱 실행 후 첫 연결"마다(실행마다) 뜨고, 평가 요청 차례인 실행에서만 건너뛴다. 사용자는 평가 요청을 보기 전에 Pro 팝업 2번 + 앱 오프닝 광고를 먼저 본다 | `ProPromotionManager.isDone`은 메모리 플래그(실행당), `controllerDidConnect()`가 `ControllerModel.isReviewRequestDue`일 때만 skip; `ARCHITECTURE.md` 결정 #13 트레이드오프 "컨트롤러를 켠 채 앱을 실행할 때마다 뜸" |
| D3 | **트리거 순간이 중립적이다.** "연결 2초 뒤"는 사용자가 아직 아무 가치도 확인하지 않은 순간일 수 있고, 게임을 하려고 패드를 켠 직후라 주의가 다른 데 있다. 테스터로 패드를 다 눌러 보고 "정상이네"를 확인한 순간 같은 **긍정 모먼트가 전혀 없다** | `didConnectedController()` → `countConnectionAndRequestReview()`의 `Task.sleep(2s)`; `TesterModel`에는 리뷰 관련 코드 없음 |
| D4 | **부정 모먼트를 막지 않는다.** 배터리 정보를 주지 않는 컨트롤러(서드파티·시뮬레이터 가상 패드)를 연결한 사용자에게도 3회차에 요청한다. 이 사용자에게 앱은 "안 되는 앱"이다 → 1★ 위험 | `hasBatteryInfo` 판정은 `updateControllerInfo()`에 있지만 리뷰 경로와 연결되지 않음 |
| D5 | **버전당 1회 소비 + 표시 여부를 모른 채 소비.** `requestReview`를 부르는 순간 그 버전 기회를 써 버린다. Apple이 할당량(365일 3회)·사용자 설정 때문에 시트를 띄우지 않아도 다음 버전 출시까지 다시 묻지 않는다. 출시 주기가 길면 기회가 몇 달씩 사라진다 | `LAST_REVIEW_REQUEST_VERSION = Bundle.main.versionString` 저장 직후 `SKStoreReviewController.requestReview(in:)` |
| D6 | **사용자 주도 평가 경로가 없다.** 설정의 "구매 및 정보"에는 구매 복원·앱 정보뿐이고, `InfoView`에는 로고·버전·완료 버튼뿐이다. 리뷰를 쓰고 싶은 사람도 App Store에서 앱을 직접 찾아가야 한다 | `SettingsContent` "Purchases and Info" 카드, `InfoView.body` |
| D7 | **deprecated API.** `SKStoreReviewController.requestReview(in:)`는 iOS 18에서 deprecated, iOS 16+는 `AppStore.requestReview(in:)` | `ControllerModel` `import StoreKit` + `SKStoreReviewController` 호출 |

**잘 된 점(유지)**: 앱 시작 흐름·광고·모달이 없을 때만 띄우고(`reviewPresentableScene()`), 30초 안에 못 띄우면 소비하지 않는 로직. 신규 설계에서도 그대로 재사용한다.

### 1.2 Android

| # | 병목 | 근거 |
|---|---|---|
| A1 | iOS와 같은 "누적 연결 3회 + 버전당 1회" | `Rules.reviewDue(connections, reviewedVersion, version)` = `connections >= 3 && reviewedVersion != version`; `MainActivity.countConnection()` |
| A2 | 긍정 모먼트 없음, 배터리 정보 없는 기기에도 요청 | `refreshControllers()`에서 `previous == null && current != null`이면 무조건 `countConnection()` |
| A3 | 설정에 Play 스토어 평가 링크 없음 | `settingsPage()` "purchases_info" 섹션: 복원 · 구독 관리 · 앱 정보뿐 |
| (양호) | Pro 팝업·광고가 없어 충돌 없음. `requestReviewFlow` **성공 시에만** 버전을 소비 | `countConnection()`의 `addOnCompleteListener` |

---

## 2. 정책 준수 체크

| 규정 | 요구 | 이번 설계의 대응 |
|---|---|---|
| Apple App Review Guidelines **5.6.1** App Store Reviews | 평가 요청은 Apple이 제공하는 API로만. 커스텀 리뷰 프롬프트 금지 | 자동 요청은 `AppStore.requestReview(in:)` / `SKStoreReviewController`만 사용. 자체 별점 UI 없음 |
| Apple **3.2.2** (평가·리뷰를 기능 사용이나 보상의 조건으로 거는 것 금지) | 리뷰 대가로 기능·이용권·보상 제공 금지 | 보상형 광고 이용권과 리뷰를 어떤 식으로도 엮지 않음. **보상 획득 직후는 트리거에서 제외**(오해 소지 차단) |
| Apple **5.6.3** Discovery Fraud | 평점·순위 조작 금지 | 감정 사전 질문으로 만족한 사람만 골라 보내는 "게이팅" 없음 |
| `SKStoreReviewController` / `AppStore.requestReview` 문서 | 365일 3회 표시 제한, 표시 여부 미통지, **버튼 응답으로 호출하지 말 것**, 수동 경로는 `action=write-review` 딥링크 | 자동 요청은 모먼트에서만. 설정 버튼은 API가 아니라 `itms-apps://…?action=write-review` 딥링크 |
| Google Play In-App Review API 가이드 | 버튼으로 API 호출 금지, 호출 전·중 질문 금지("앱이 마음에 드세요?"), 카드 변경·덮기 금지, 할당량 비공개 | 자동 요청만 API, 수동 버튼은 `market://details?id=` 링크. 사전 질문 없음 |
| Google Play 정책 "평점·리뷰·설치" | 인센티브 리뷰 금지 | Android는 광고·보상 자체가 없음 |

> 브리프에 적힌 **1.1.7**은 리뷰와 무관한 조항(시사 사건을 이용한 유해 콘텐츠)으로 알고 있다. 리뷰 관련 근거는 위의 5.6.1 · 3.2.2 · 5.6.3이다. 조항 번호는 제출 전 Apple 최신 원문과 대조할 것.

---

## 3. 목표 동작 (양 플랫폼 공통 규칙)

### 3.1 긍정 모먼트 (자동 요청을 시도하는 순간)

| 모먼트 | 조건 | 시도 시점 | 근거 |
|---|---|---|---|
| **M1 테스터 점검 완료** | 테스터 화면 1회 방문 동안 서로 다른 입력 **6개 이상** 확실히 사용(버튼 누름, 트리거 ≥ 0.5, 스틱 기울기 ≥ 0.5, 방향키, L3/R3, 터치패드, Create/Options/PS) | 테스터 탭을 **떠날 때**(다른 탭으로 이동). 1초 뒤부터 띄울 수 있을 때까지 최대 30초 대기 | "내 패드 다 정상이네"를 확인한 순간. 테스트 도중에는 방해하지 않음 |
| **M2 배터리 조회 성공 (2회차부터)** | 연결 이벤트 + `hasBatteryInfo == true` + 누적 연결 **2회 이상** | 연결 3초 뒤부터 최대 30초 대기 | 앱의 핵심 가치를 두 번째로 받은 순간. 3회 → 2회로 낮춰 D1 해소 |

**제외(의도적으로 묻지 않음)**: 첫 실행의 연결 직후, 배터리 정보 없는 컨트롤러를 본 실행 전체(D4), 보상형 광고 이용권 획득 직후, 구매·복원 직후, 앱 오프닝 광고·Pro 팝업·구매 화면·알림/ATT 팝업이 떠 있는 동안, 연결 해제 직후.

### 3.2 빈도·쿨다운 (버전 기반 → 날짜 기반, D5 해소)

| 항목 | 값 | 설명 |
|---|---|---|
| 자동 요청 후 다음 자동 요청까지 | **60일** | API 호출 = 시도로 간주하고 소비. Apple(365일 3회)·Google 할당량이 다시 거른다. 버전과 무관 |
| 사용자가 "앱 평가하기"를 누른 뒤 | **365일** 자동 요청 안 함 | 이미 평가하러 간 사람을 다시 귀찮게 하지 않음 |
| 띄울 수 없어 30초를 넘긴 경우 | 소비 안 함 | 다음 모먼트에서 재시도 (기존 동작 유지) |
| 한 실행에서 요청 | 최대 1회 | 진행 중 플래그로 중복 방지 |
| 마이그레이션 | 없음 | 기존 `LAST_REVIEW_REQUEST_VERSION` 값은 무시. 기존 버전 기반 로직도 새 버전에서는 다시 물었으므로 동작상 차이 없음 |

저장 키는 하나만 쓴다: **`REVIEW_NEXT_ALLOWED_DATE`**(다음 자동 요청 가능 시각). 자동 요청 시 `now + 60일`, 수동 버튼 시 `now + 365일`을 저장한다. 값이 없으면 "한 번도 묻지 않음".

### 3.3 Pro 팝업과의 우선순위 (iOS 전용, D2 해소)

- `ReviewPromptManager.isDue` = `!이번 실행에 배터리 정보 없는 컨트롤러를 봄 && (REVIEW_NEXT_ALLOWED_DATE ?? 과거) <= now`
- **`isDue`인 실행에서는 Pro 팝업을 띄우지 않는다.** (기존 `ControllerModel.isReviewRequestDue`를 대체. 기존과 같은 "평가 차례인 실행은 Pro 팝업 생략" 패턴을 날짜 기반으로 바꾼 것)
- 결과:
  - 신규 사용자: 평가 요청을 한 번 시도할 때까지(보통 1~2회차 실행) Pro 팝업이 뜨지 않는다. 시도 후 60일 동안은 기존처럼 실행마다 Pro 팝업이 뜬다.
  - 한 실행에서 Pro 팝업과 평가 요청은 **자동으로 서로 배타적**이다(Pro는 `!isDue`일 때만, 평가는 `isDue`일 때만).
  - 배터리 정보 없는 컨트롤러 사용자: `isDue == false` → 평가 요청 없음, Pro 팝업은 기존대로.
- **트레이드오프**: 한 번만 실행하고 떠나는 사용자는 Pro 팝업을 못 본다. 90일 IAP 3건 규모라 손실은 작다고 판단. 후속 BM 설계에서 뒤집으려면 `ProPromotionManager.controllerDidConnect()`의 조건 한 줄만 바꾸면 된다.

---

## 4. iOS 구현 스펙

### 4.1 작업 순서와 충돌 회피 (중요)

현재 `Feature/charcoal-mint-ui`에 미커밋 변경이 있다. **stash·checkout·revert 금지.**

1. 코디네이터/사용자에게 charcoal-mint 변경을 먼저 커밋했는지 확인한다. 커밋됐다면 그 HEAD에서 `Feature/review-prompt` 브랜치를 만든다(`Feature/` 대문자 prefix 필수).
2. 커밋 전이라면 같은 작업 트리에서 **아래 표의 줄만** 고친다. 미커밋 파일은 **추가만** 하고, 기존 줄 재정렬·포맷팅 금지.

| 파일 | 미커밋 변경 | 이번 작업 | 충돌 위험 |
|---|---|---|---|
| `Sources/Models/ReviewPromptManager.swift` | — (신규) | 신규 파일 | 없음 |
| `Controllers.xcodeproj/project.pbxproj` | 없음 | 신규 파일 2개 등록(앱 타깃, UI 테스트 타깃). 동기화 폴더 미사용이라 등록 필요 | 낮음 |
| `Sources/Controller/ControllerModel.swift` | 없음 | 리뷰 코드 제거·교체 | 없음 |
| `Sources/Models/ProPromotionManager.swift` | 없음 | 조건 1줄 교체 | 없음 |
| `Sources/Setting/SettingViewController.swift` | 없음 | 설정 행 1개 추가 | 없음 |
| `Sources/Extensions/StringKey+.swift` | 없음 | 키 1개 추가, 1개 삭제 | 없음 |
| `Sources/Tester/TesterModel.swift` | **있음** | 프로퍼티 1개 + 입력 처리 1줄 + 메서드 1개 **추가만** | 중 (추가만 하면 낮음) |
| `Sources/Tester/TesterView.swift` | **있음** | `.onDisappear` 한 줄에 호출 추가 | 중 |
| `Supporting Files/*.lproj/Localizable.strings` ×9 | **있음** (각 1줄) | **파일 끝에 1줄 추가만** | 낮음 |
| `ControllerKit/Sources/Controller/ControllerInput+Tested.swift` | — (신규) | 신규 파일. 패키지라 자동 포함 | 없음. 단 `ControllerInput`의 터치패드 case(미커밋)에 의존 → charcoal-mint 커밋 전제 |
| `ControllerKit/Tests/ControllerKitTests/TestedControlTests.swift` | — (신규) | 신규 테스트 파일 | 없음 |
| `ControllersUITests/ReviewEntryTests.swift` | — (신규) | 신규 UI 테스트 | 없음 (`AppearanceTests.swift`는 미커밋이라 건드리지 않음) |

### 4.2 신규: `ReviewPromptManager.swift` (`Sources/Models/`)

기존 `ControllerModel`의 리뷰 코드(`isReviewRequestDue`, `countConnectionAndRequestReview()`, `reviewPresentableScene()`)를 옮겨 오고 규칙만 바꾼다. 싱글톤(프로젝트 컨벤션).

```swift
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

    /// 연결 2초 뒤가 아니라 값을 본 3초 뒤부터, 띄울 수 있을 때까지 최대 30초 기다린다.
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
        AppOpenAdManager.shared.skipNextAd()
        let path = "app/id\(Self.appStoreID)?action=write-review"
        UIApplication.shared.open(URL(string: "itms-apps://itunes.apple.com/\(path)")!) { opened in
            if !opened { UIApplication.shared.open(URL(string: "https://apps.apple.com/\(path)")!) }
        }
    }

    /// 앱이 활성 상태이고 시작 흐름·광고·모달이 없을 때만 평가를 띄울 화면을 돌려준다. (기존 로직 그대로)
    private static func presentableScene() -> UIWindowScene? {
        guard ProPromotionManager.shared.isLaunchFlowFinished,
              !AppOpenAdManager.shared.isShowingAd,
              !RewardedPassManager.shared.isShowingAd,
              UIApplication.shared.applicationState == .active,
              let topViewController = UIApplication.topViewController(),
              topViewController.presentingViewController == nil else { return nil }
        return topViewController.view.window?.windowScene
    }
}
```

구현 메모:
- `Task {}`는 `@MainActor` 클래스 안이라 메인 액터를 이어받는다. `isRequesting`의 `defer`는 Task 안에 둔다.
- `AppStore.requestReview(in:)`가 현재 SDK에서 사용 불가면 `SKStoreReviewController` 단일 호출로 두고 주석으로 남긴다.

### 4.3 `StringKey+.swift`

```swift
static let REVIEW_NEXT_ALLOWED_DATE: String = "reviewNextAllowedDate"
```
`LAST_REVIEW_REQUEST_VERSION`은 더 이상 쓰지 않으므로 삭제(저장된 옛 값은 무해).

### 4.4 `ControllerModel.swift`

1. `init()`의 `-ACReviewTest` 블록을 다음으로 교체:
   ```swift
   // -ACReviewTest YES: 쿨다운을 지우고 배터리 조회 모먼트를 한 번 흉내 내 평가 요청 경로를 탄다.
   if UserDefaults.standard.bool(forKey: "ACReviewTest") {
       UserDefaults.standard.removeObject(forKey: StringKey.REVIEW_NEXT_ALLOWED_DATE)
       Task { @MainActor in ReviewPromptManager.shared.record(.batteryChecked) }
   }
   ```
2. `didConnectedController()`에서 `countConnectionAndRequestReview()` 호출과 그 아래 Pro 팝업 `Task`를 하나로 합친다. `updateControllerInfo()`가 먼저 돌아 `hasBatteryInfo`가 정해진 뒤다.
   ```swift
   let defaults = UserDefaults.standard
   let count = defaults.integer(forKey: StringKey.CONTROLLER_CONNECT_COUNT) + 1
   defaults.set(count, forKey: StringKey.CONTROLLER_CONNECT_COUNT)
   let hasBatteryInfo = self.hasBatteryInfo
   Task { @MainActor in
       let review = ReviewPromptManager.shared
       // 배터리 정보가 없는 컨트롤러는 앱이 '안 되는' 순간이라 이번 실행에서는 묻지 않는다.
       if !hasBatteryInfo { review.sawUnsupportedController = true }
       else if count >= 2 { review.record(.batteryChecked) }
       // 평가 차례(isDue)가 먼저 정해진 뒤 Pro 팝업 여부를 정한다.
       ProPromotionManager.shared.controllerDidConnect()
   }
   ```
3. `// MARK: - Review Request` extension 전체(`isReviewRequestDue`, `countConnectionAndRequestReview()`, `reviewPresentableScene()`) 삭제. `import StoreKit`도 다른 사용처가 없으면 삭제.

### 4.5 `ProPromotionManager.swift`

`controllerDidConnect()`의 조건만 교체:
```swift
// 평가 요청 차례인 실행에서는 Pro 팝업을 건너뛴다. 한 실행에 두 가지를 같이 띄우지 않는다.
if ReviewPromptManager.shared.isDue {
```

### 4.6 `TesterModel.swift` (미커밋 파일 — 추가만)

- 프로퍼티 추가(`@Published` 아님, 화면에 안 그림):
  ```swift
  /// 이번 방문에서 확실히 써 본 입력. 평가 요청의 '점검 완료' 판단에 쓴다.
  private(set) var testedControls = Set<String>()
  ```
- `didUpdateControllerInput(input:)`의 `DispatchQueue.main.async` 블록 첫 줄에 추가:
  ```swift
  if let control = input.testedControl { self.testedControls.insert(control) }
  ```
- 메서드 추가:
  ```swift
  func finishTesting() {
      restoreSystemGestures()
      ReviewPromptManager.shared.testerDidFinish(testedControls: testedControls.count)
  }
  ```
  `TesterView`는 `MainTabView`에서 `if selection == .tester { TesterView() }`로 매번 새로 만들어지므로(`@StateObject` 새 인스턴스) 집합을 따로 비울 필요가 없다.

### 4.7 `TesterView.swift` (미커밋 파일 — 한 줄)

```swift
.onDisappear { model.finishTesting() }   // 기존: model.restoreSystemGestures()
```

### 4.8 신규: `ControllerKit/Sources/Controller/ControllerInput+Tested.swift`

입력 → "확실히 쓴 컨트롤 이름" 매핑. 컨트롤러 도메인 로직이라 ControllerKit에 두고 `swift test`로 검증한다.

```swift
extension ControllerInput {
    /// 테스터 '점검 완료' 판단용. 확실히 누르거나 끝까지 민 입력만 컨트롤 이름을 돌려준다.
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
```
`switch`가 exhaustive라 `ControllerInput`에 case가 늘면 컴파일 에러로 알 수 있다.

### 4.9 `SettingViewController.swift`

`SettingsContent`의 "Purchases and Info" 카드에서 복원 행과 앱 정보 행 사이에 추가:
```swift
Divider().padding(.leading, 64)
settingsRow("Rate App".localized, icon: "star", action: { ReviewPromptManager.shared.openWriteReview() })
    .accessibilityIdentifier("settings.rate")
```
`InfoView`는 바꾸지 않는다(진입점 하나면 충분, 필요해지면 같은 메서드를 호출하는 버튼 1개 추가).

### 4.10 로컬라이제이션 (9개 언어, 키 1개)

각 `Supporting Files/<lang>.lproj/Localizable.strings` **파일 끝에 한 줄 추가**. 키 집합은 `ko`와 같게 유지.

| 언어 | `"Rate App"` 값 |
|---|---|
| ko | `앱 평가하기` |
| en | `Rate the App` |
| ja | `アプリを評価する` |
| es | `Valorar la app` |
| pt-BR | `Avaliar o app` |
| ru | `Оценить приложение` |
| tr | `Uygulamayı Değerlendir` |
| fr | `Noter l’app` |
| de | `App bewerten` |

위젯 `.lproj`는 변경 없음.

### 4.11 DEBUG 플래그

| 인자 | 동작 |
|---|---|
| `-ACReviewTest YES` | 쿨다운 키를 지우고 `batteryChecked` 모먼트를 한 번 실행. **`-ACScreenshot` 없이** 실행해야 시작 흐름이 끝나 시트가 뜬다(개발 빌드는 Apple 할당량과 무관하게 항상 표시). 로그 `Review requested (moment: batteryChecked)` 확인 |
| `-ACScreenshot YES` | 모든 자동 평가 요청 차단(`record` 첫 줄). `-ACMockInput YES` 테스터 fixture가 서로 다른 입력 7개(face.a·dpad·trigger.l2·l3·r3·touchpad·touchpad.click)를 넣어도 탭 이동 시 요청하지 않음 |

`AGENTS.md`의 "DEBUG 실행 인자" 목록에서 `-ACReviewTest` 설명을 위 표 내용으로 갱신하고, `ARCHITECTURE.md`에 "결정 #14 — 평가 요청: 긍정 모먼트 + 날짜 쿨다운 + Pro 팝업 양보"를 추가한다.

### 4.12 테스트·검증

**자동 (실행 가능한 검사 1개씩)**

1. `swift test --package-path Controllers/ControllerKit` — 신규 `TestedControlTests.swift`:
   - 누름 → 이름, 뗌 → nil (face·shoulder·L3/R3·touchpad.click·aux)
   - 트리거 0.49 → nil, 0.5 → `trigger.l2`
   - 스틱 (0.35, 0.3) → nil(기울기 0.46), (0.5, 0) → `stick.left`
   - 방향키 (0, 0) → nil, (0, 1) → `dpad`
   - `ScreenshotFixture`의 `-ACMockInput` 입력 9개를 넣으면 서로 다른 이름이 6개 이상(= fixture가 문턱을 넘는다는 사실을 고정 → 스크린샷 모드 차단이 필요한 이유)
2. `xcodebuild test … -scheme Controllers-UI` — 신규 `ReviewEntryTests.swift`:
   - `-ACScreenshot YES -ACTab setting -AppleLanguages (en)` 실행 → `app.buttons["settings.rate"]`가 존재하고 레이블에 "Rate the App" 포함
   - 탭은 하지 않는다(시뮬레이터에 App Store가 없고 앱 밖으로 나감)
3. 9개 언어 키 집합 일치: 기존 검증 방식대로 `ko`와 다른 8개 언어의 키 목록 diff가 비어 있는지

**수동 (본인 시뮬레이터 `<워크트리>-review`, `id=<UDID>` 지정, 끝나면 shutdown)**

| # | 절차 | 기대 |
|---|---|---|
| V1 | `-ACReviewTest YES`로 실행 | 시작 흐름 뒤 평가 시트 표시, 로그 `Review requested (moment: batteryChecked)`. 같은 실행에서 Pro 팝업 없음 |
| V2 | V1 직후 재실행(인자 없이) + 가상 컨트롤러 연결 | 쿨다운 중이라 요청 없음, Pro 팝업은 표시 |
| V3 | 실기기: 앱 삭제 후 설치 → DualSense 연결 → 테스터에서 6개 이상 입력 → 배터리 탭으로 이동 | 약 1초 뒤 평가 시트(개발 빌드). 첫 실행 연결 시 Pro 팝업 없음 |
| V4 | 실기기: 배터리 정보 없는 패드(또는 시뮬레이터 가상 Gamepad) 연결 | 그 실행에서 평가 요청 없음 |
| V5 | 설정 → 앱 평가하기 | App Store 리뷰 작성 화면 열림, 앱 복귀 시 앱 오프닝 광고 없음(`skipNextAd`) |
| V6 | 보상형 광고 이용권 획득 직후 | 평가 요청 없음(트리거 아님) |
| V7 | 테스터에서 5개 이하만 누르고 탭 이동 | 요청 없음 |

---

## 5. Android 구현 스펙 (`../AchaCharge-android`, `feature/charcoal-mint-ui` 미커밋 변경 있음)

브랜치·커밋 원칙은 iOS와 같다(stash·revert 금지, 커밋 후 새 브랜치 권장, 브랜치 prefix는 Android 저장소 관례를 따른다).

| 파일 | 미커밋 | 변경 |
|---|---|---|
| `Rules.kt` | 없음 | `reviewDue` 교체 + 상수 |
| `src/test/.../RulesTest.kt` | 없음 | 리뷰 테스트 교체 |
| `Controllers.kt` (`InputState`) | 없음 | `tested` 집합 추가 |
| `MainActivity.kt` | **있음** | 3곳 (연결 카운트, 탭 이동, 설정 행) |
| `res/values*/strings.xml` ×9 | **있음** | `</resources>` 앞에 1줄 추가 |

### 5.1 `Rules.kt`

```kotlin
const val REVIEW_COOLDOWN_MS = 60L * 24 * 60 * 60 * 1000
const val REVIEW_MANUAL_COOLDOWN_MS = 365L * 24 * 60 * 60 * 1000
const val TESTED_CONTROLS_NEEDED = 6
// object Rules 안:
fun reviewDue(nextAllowedAt: Long, now: Long, unsupported: Boolean) = !unsupported && now >= nextAllowedAt
```
기존 `reviewDue(connections, reviewedVersion, version)` 삭제.

### 5.2 `InputState` (`Controllers.kt`)

```kotlin
/** 테스터 한 번 방문에서 확실히 써 본 입력. reset()으로 지우지 않는다(일시정지·포커스 이동 때도 reset이 불림). */
val tested = mutableSetOf<String>()
```
- `key()`: `if (pressed) tested += "key$code"`
- `motion()` 끝: `if (lx * lx + ly * ly >= .25f) tested += "ls"`, `rx·ry` → `"rs"`, `lt >= .5f` → `"lt"`, `rt >= .5f` → `"rt"`, `dx != 0f || dy != 0f` → `"dpad"`

### 5.3 `MainActivity.kt`

1. 필드: `private var unsupportedSeen = false`
2. `refreshControllers()`의 `if (previous == null && current != null && !Fixture.enabled) countConnection()` → `countConnection(current?.battery?.percent != null)`
3. `countConnection(hasBattery: Boolean)`:
   ```kotlin
   val count = prefs.getInt("connectCount",0) + 1
   prefs.edit().putInt("connectCount",count).apply()
   if (!hasBattery) { unsupportedSeen = true; return }
   if (count >= 2) requestReview(3_000)
   ```
4. 기존 `countConnection()` 본문의 Runnable(최대 32초 대기·포커스 확인·`requestReviewFlow`)을 `requestReview(delayMs: Long)`로 옮긴다. 바뀌는 곳:
   - 시작 조건: `if (Fixture.enabled || !Rules.reviewDue(prefs.getLong("reviewNextAt",0), System.currentTimeMillis(), unsupportedSeen) || reviewRequesting) return` (`reviewRequesting` 필드로 실행 중 중복 방지)
   - 성공 시 저장: `prefs.edit().putLong("reviewNextAt", System.currentTimeMillis() + REVIEW_COOLDOWN_MS).apply()` (기존 `reviewVersion` 대신)
5. 탭 클릭 핸들러 `if (tab != index) { … }` 첫머리에:
   ```kotlin
   if (tab == 1 && input.tested.size >= TESTED_CONTROLS_NEEDED) requestReview(1_000)
   input.tested.clear()
   ```
6. `settingsPage()`의 `manage_subscription` 행 다음:
   ```kotlin
   row(getString(R.string.rate_app)) {
       prefs.edit().putLong("reviewNextAt", System.currentTimeMillis() + REVIEW_MANUAL_COOLDOWN_MS).apply()
       try { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$packageName"))) }
       catch (_: android.content.ActivityNotFoundException) { openUrl("https://play.google.com/store/apps/details?id=$packageName") }
   }
   ```
   Debug 빌드는 `com.arex.achacharge.debug`라 스토어 페이지가 없다(정상). 수동 버튼에서 `ReviewManager`를 부르지 않는다(Google 가이드).

### 5.4 문자열 `rate_app` (9개 파일, `</resources>` 바로 앞)

| 폴더 | 값 |
|---|---|
| `values` (en) | `Rate the app` |
| `values-ko` | `앱 평가하기` |
| `values-ja` | `アプリを評価する` |
| `values-es` | `Valorar la app` |
| `values-pt-rBR` | `Avaliar o app` |
| `values-ru` | `Оценить приложение` |
| `values-tr` | `Uygulamayı değerlendir` |
| `values-fr` | `Noter l\'app` |
| `values-de` | `App bewerten` |

### 5.5 테스트

- `RulesTest.reviewRequestFromThirdConnectionOncePerVersion` → `reviewDueByCooldownAndSupport`로 교체:
  `assertTrue(Rules.reviewDue(0, 1, false))`, `assertFalse(Rules.reviewDue(10, 5, false))`, `assertTrue(Rules.reviewDue(10, 10, false))`, `assertFalse(Rules.reviewDue(0, 1, true))`
- 기존 문자열 키 집합 단위 테스트가 9개 언어 `rate_app`을 잡는지 확인
- 수동: `FakeReviewManager`는 쓰지 않는다(의존성·코드 추가 없이). 내부 테스트 트랙/내부 앱 공유에서 실제 카드 확인, 설정 "앱 평가하기" → Play 스토어 앱 열림

---

## 6. 수용 기준 (Definition of Done)

- [ ] iOS: 위 표의 파일만 변경, 미커밋 파일은 추가 줄만 있는 diff
- [ ] iOS: `Controllers` 빌드, `swift test --package-path Controllers/ControllerKit`, `Controllers-UI` 테스트 통과
- [ ] iOS: 수동 V1~V7 결과 기록
- [ ] Android: `testDebugUnitTest lint assembleDebug` 통과
- [ ] 9개 언어 키 집합이 양 플랫폼 모두 ko와 일치
- [ ] `AGENTS.md` DEBUG 인자 설명, `ARCHITECTURE.md` 결정 #14 갱신. `MEMORY.md` 5절 2번 이슈에 "개선 스펙 작성·구현 중" 상태 반영
- [ ] 사용한 시뮬레이터 shutdown

## 7. 효과 측정

- 기준선: 2026-12-05 공개 App Store 16개국 누적 평점 **6건**(MEMORY 5절). Google Play 평점 수는 최신 지표 수집 결과로 기준선을 잡는다.
- 출시 후 30·60·90일: ASC "평가 및 리뷰" 신규 평점 수 / 같은 기간 최초 다운로드 수. 목표(가설): 다운로드 대비 평점 비율 **10% 이상**.
- 앱 안에는 분석 SDK가 없어 "시트가 실제로 떴는지"는 알 수 없다(Apple·Google 모두 알려 주지 않음). 로그는 개발 확인용으로만 쓴다.
- 1점·2점 비율이 오르면 M2(배터리 조회) 트리거부터 끄고 M1만 남긴다(`count >= 2` 분기 제거).
