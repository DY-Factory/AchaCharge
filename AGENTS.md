# AGENTS.md

> AchaCharge 저장소의 에이전트 공용 규칙. 모든 세션에서 자동으로 읽히므로 **매번 필요한 규칙만** 둔다.
> 현재 버전·스토어 ID·운영 상태는 [MEMORY.md](MEMORY.md), 상황별 절차는 아래 문서 지도에 있다. 같은 내용을 두 곳에 적지 않는다.

## 먼저 지킬 것

1. **미커밋 변경 보호**: 작업 전에 `git status`를 확인하고, 지시받지 않은 기존 변경을 되돌리거나 덮어쓰지 않는다.
2. **상품 ID·가격 하드코딩 금지**: ID는 `ProductIDs.plist`, 가격은 `Product.displayPrice`를 쓴다.
3. **유료 권한 판정은 `PremiumAccess.isActive`만** 쓴다(macOS는 `MacStoreManager.isProActive`).
4. **사용자 문구는 9개 언어 모두** 추가한다. macOS 앱은 `ko`/`en`(`MacCopy`)만 쓴다.
5. **실제 광고 단위를 클릭하지 않는다.** DEBUG 빌드는 Google 테스트 광고 단위를 쓴다.
6. **비밀번호·토큰·키 내용을 저장소에 적지 않는다.**

## 맡은 권한

사용자는 이 앱의 일을 에이전트에게 맡겼다(2026-12-29). 스스로 정하고 끝까지 진행한 뒤 결과를 보고한다. 되묻느라 멈추지 않는다.

- **맡은 일**: 실험 운영, 기획, 구현, 문서, PR 생성, CI 통과 후 `develop` 머지, 브랜치 정리, 출시와 심사 제출([docs/release.md](docs/release.md)의 검증을 모두 통과했을 때), 마케팅 기획과 원고·이미지·영상 제작([docs/marketing.md](docs/marketing.md)).
- **실험 운영**: 다음 가설과 행동을 스스로 정한다. 확인일이 된 실험의 자료를 모아 판단하고, 결과와 다음 가설을 실험 기록에 남긴 뒤 구현까지 이어 간다. 판단 기준은 자료를 보기 전에 적고, 표본이 모자라면 결론을 내리지 않는다. 세션을 시작할 때 `MEMORY.md` §2에서 확인일이 지난 실험이 있는지 본다.
- **사용자에게 묻는 일**: 판매 가격 변경, 돈이 드는 결제, 되돌릴 수 없는 삭제(앱·상품·사용자 데이터), 약관·개인정보 고지처럼 법적 책임이 생기는 공개 문구.
- **사용자만 할 수 있는 일**: 본인 계정 로그인·이중 인증·Touch ID, 콘텐츠 데스크의 승인과 게시.

## 프로젝트

무선 게임 컨트롤러의 배터리 잔량을 알려 주고 버튼·스틱·트리거 입력을 점검하는 앱. 표시명은 ko `아차 충전 !` / en `Ah Charge!` / ja `忘れないで！`.

| 위치 | 내용 |
|---|---|
| `AchaCharge/` (이 저장소) | iOS 앱·위젯, macOS 메뉴 막대 앱, 공용 패키지 `ControllerKit` |
| `../AchaCharge-android/` | 독립 Kotlin Android 저장소. 규칙은 그쪽 `AGENTS.md` |
| `../AchaCharge-store/` | 스토어 ASO 자료(`aso-asis.md`, `aso-tobe.md`)와 스크린샷 |

- **지원 OS**: 앱·위젯 iOS 15.0+, Live Activity 16.1+(런타임 가드), `ControllersTests` 16.4, macOS 14.1+. iOS와 macOS는 번들 ID가 같은 유니버설 앱이다.
- **의존성**: SwiftyStoreKit 0.16.4, Google Mobile Ads 13.x, Google UMP 3.x(SPM), 로컬 패키지 `ControllerKit`. Tuist는 쓰지 않는다.
- **컨트롤러**: DualSense 공식 지원. Xbox 컨트롤러가 연결되면 테스터가 Xbox 배치로 바뀐다(`Controller.layout`).

## 문서 지도 (필요할 때만 읽는다)

| 이런 일을 할 때 | 읽을 문서 |
|---|---|
| 출시, 심사 제출, 태그 | [docs/release.md](docs/release.md) |
| 구매·복원·환불 실기기 테스트 | [docs/sandbox-testing.md](docs/sandbox-testing.md) |
| 무료/Pro 경계, 상품, 가격, 결제 화면 카드 | [docs/free-pro-boundary.md](docs/free-pro-boundary.md) (정본) |
| 실험을 이어가거나 측정 이벤트를 바꿈 | [reports/experiment-log.md](reports/experiment-log.md), [docs/promo-analytics.md](docs/promo-analytics.md) |
| 블로그·인스타그램·영상 등 마케팅 | [docs/marketing.md](docs/marketing.md) |
| 구조를 바꾸거나 이유를 확인 | [ARCHITECTURE.md](ARCHITECTURE.md) |
| 화면·색상 작업 | [DESIGN.md](DESIGN.md) |
| 그 밖의 문서 찾기, 문서 쓰기 | [docs/index.md](docs/index.md) |

## 빌드와 테스트

이 Mac에서는 `xcodebuild`를 `heavy run ios --`로 실행한다. 시뮬레이터는 직접 만들어 UDID로 지정하고, 보고하기 전에 끈다.

```bash
# iOS 빌드 (시뮬레이터를 켜지 않는다, CI와 같은 destination)
heavy run ios -- xcodebuild build -project Controllers/Controllers.xcodeproj -scheme Controllers \
  -destination 'generic/platform=iOS Simulator' -configuration Debug CODE_SIGNING_ALLOWED=NO

# macOS 빌드
heavy run ios -- xcodebuild build -project Controllers/Controllers.xcodeproj -scheme Controllers-macOS \
  -destination 'generic/platform=macOS' -configuration Debug CODE_SIGNING_ALLOWED=NO

# 화면 UI 테스트
UDID=$(xcrun simctl create "<워크트리 이름>-ui" "iPhone 17 Pro")
heavy run ios -- xcodebuild test -project Controllers/Controllers.xcodeproj -scheme Controllers-UI \
  -destination "id=$UDID" -collect-test-diagnostics never CODE_SIGNING_ALLOWED=NO
xcrun simctl shutdown "$UDID"

# ControllerKit 단위 테스트, 로컬 프리플라이트
swift test --package-path Controllers/ControllerKit
python3 scripts/release_preflight.py --local
bash scripts/test_promo_analytics.sh   # 측정 이벤트 검증, 네트워크 차단
python3 scripts/release_preflight_macos.py --local
```

- **scheme**: `Controllers`(iOS 앱), `Controllers-UI`(화면 UI 테스트), `ControllersWidgetExtension`(위젯·Live Activity), `Controllers-macOS`(메뉴 막대 앱).
- `ControllersTests`는 `Controllers` scheme에 등록되어 있지 않다. 화면은 `Controllers-UI`, 패키지는 `ControllerKit` 테스트로 확인한다.
- `ControllerKit`을 고치면 iOS 빌드, macOS 빌드, `swift test`를 **모두** 확인한다.
- 시뮬레이터에서 App Group 공유를 확인하려면 `CODE_SIGN_IDENTITY=- CODE_SIGNING_ALLOWED=YES`로 빌드한다.
- CI([ios.yml](.github/workflows/ios.yml))는 `main`/`develop` push·PR에서 iOS 빌드, macOS 빌드, 두 프리플라이트, 측정 이벤트 검증, `ControllerKit` 테스트를 돌린다. UI 테스트는 돌리지 않는다.

### DEBUG 실행 인자

정의: [ScreenshotFixture.swift](Controllers/Controllers/Sources/Debug/ScreenshotFixture.swift)

- `-ACScreenshot YES`: 시작 팝업·광고·자동 평가 요청을 막고 실제 컨트롤러 이벤트를 무시한다.
- `-ACMockBattery 0.42`(`-1`은 정보 없음), `-ACMockCharging YES`, `-ACMockVendor "<이름>"`(Xbox가 들어가면 Xbox 배치), `-ACMockInput YES`, `-ACMockLiveActivity YES`
- `-ACTab controller|tester|setting`, `-ACPaywall YES`, `-ACPaywallConfigURL <url>`
- `-ACReviewTest YES`: 평가 요청 쿨다운을 지우고 `batteryChecked`를 한 번 실행한다. `-ACScreenshot` 없이 실행하고 로그 `Review requested (moment: batteryChecked)`를 확인한다.
- `-ACAnalyticsTest YES`: Debug에서 측정 이벤트를 테스트 채널로 보낸다. `-ACScreenshot`과 함께 쓰면 수집하지 않는다.
- `-ACMacPro YES`: macOS에서 Pro를 강제로 켠다.
- 설정의 **[DEBUG] Sandbox 환불 요청**(`settings.debugRefund`)은 출시 빌드에 없다.
- 백그라운드 알림(LLDB, 앱 일시정지 상태): `e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"com.controller.battery"]`

## 코드 위치

| 경로 (`Controllers/` 아래) | 내용 |
|---|---|
| `Controllers/Applications/` | `AppDelegate`(BGTask·IAP), `SceneDelegate`(루트 뷰·시작 흐름) |
| `Controllers/Sources/{Controller,Tester,Setting}/` | 화면별 뷰와 모델 |
| `Controllers/Sources/Models/` | StoreKit, 광고, 평가 요청, Live Activity, 위젯 공유 상태 |
| `Controllers/Supporting Files/` | `Info.plist`, `ProductIDs.plist`, `PaywallConfig.json`, 에셋, 9개 언어 `.lproj` |
| `ControllersWidget/` | 홈·잠금 화면 위젯, Live Activity |
| `Controllers-macOS/` | 메뉴 막대 앱, 테스터 창, 오버레이 HUD, StoreKit 2 Pro |
| `ControllerKit/` | 연결·배터리·입력 처리 |

## 코드 규칙

### UI와 상태
- 새 화면은 SwiftUI로 만든다. iOS 16+/17+ API(`NavigationStack`, `@Observable` 등)는 `#available`로 감싼다.
- `IAPOnboardingViewController`는 UIKit을 유지한다. `SettingViewController`는 SwiftUI `SettingsContent`를 호스팅한다.
- 상태는 화면별 `ObservableObject`와 `GameControllerManager` delegate(`addDelegate(_:)` 다중, `inputDelegate` 단일)로 관리한다. DI 컨테이너 없이 `.shared` 싱글톤을 쓴다.
- 색은 Charcoal/Mint 토큰(`AppTheme.swift`, `Assets.xcassets`)을 쓰고 새 색은 Light/Dark를 모두 정의한다.
- **임의로 고치지 않을 오타**: `MainTabView.TabType.controlelr`, `GameControllerManager.getControlelrInfo()`. 별도 리팩토링으로 분리한다.

### 저장과 위젯
- `UserDefaults.shared`(`group.arex.achaCharge`)는 위젯과 공유하는 상태와 알림 기준값에 쓴다. 쓰기는 `WidgetSharedState.swift`로만 한다.
- `UserDefaults.standard`는 구매 권한 캐시, 광고 이용권 만료, 연결 횟수, 평가 요청 상태에 쓴다. 키는 모두 `StringKey`에 정의한다.
- required reason API를 추가하면 앱과 위젯의 `PrivacyInfo.xcprivacy`를 함께 갱신한다(현재 앱 `CA92.1`+`1C8F.1`, 위젯 `1C8F.1`).
- 위젯에서 앱으로 데이터를 쓰거나 알림을 보내는 구조를 다시 넣지 않는다.

### 결제·광고·평가
- iOS 구매는 SwiftyStoreKit, 권한 판정·복원·가격은 StoreKit 2로 처리한다. macOS는 모두 StoreKit 2다.
- 상품이 여는 기기는 ID 규칙(`ProductScope`)으로, 결제 화면 카드는 `PaywallConfig.json`과 원격 설정으로 정한다.
- 광고는 `!PremiumAccess.isActive` 사용자가 보상형 버튼을 누를 때만 UMP 동의 → ATT → SDK 시작 → 로드 순서로 진행한다. 앱 오프닝 광고와 시작 시점 동의 팝업을 다시 넣지 않는다.
- 평가는 시스템 API와 사용자가 누르는 평가 버튼만 쓴다. 리뷰 보상과 부정 리뷰 차단은 금지다. 자동 요청은 `ReviewPromptManager` 한곳에서 한다.

### 문구
- 언어는 `ko`, `en`, `ja`, `es`, `pt-BR`, `ru`, `tr`, `fr`, `de`. `Localizable.strings`의 키 집합을 `ko`와 같게 유지하고, 위젯 문구도 함께 고친다.

## 브랜치와 커밋

- `develop`이 통합 브랜치이자 기본 브랜치다. `Feature/*`, `fix/*`, `docs/*`에서 `develop`으로 PR을 연다.
- PR이 머지되면 작업 브랜치를 **로컬과 원격에서 모두** 지운다(`gh pr merge --merge --delete-branch`). 끝 커밋이 `develop`에 들어갔는지 먼저 확인하고, `main`·`develop`·`release`와 열린 PR의 브랜치는 지우지 않는다.
- 소문자 `feature/`는 쓰지 않는다(macOS 파일시스템이 대소문자를 구분하지 않아 ref가 깨진다). Orca가 소문자로 만들면 `Feature/`로 바꾼다.
- 커밋 메시지에 플랫폼 스코프를 적는다: `feat(iOS):`, `feat(macOS):`, `fix(ControllerKit):`.
- iOS(앱+위젯)와 macOS의 `MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`은 따로 관리한다.
- **`release`에 push하면 iOS 빌드가 자동으로 올라간다.** 출시할 때만, [docs/release.md](docs/release.md)를 읽고 push한다.

## 문서 갱신

- 규칙은 이 파일, 현재 상태는 `MEMORY.md`에만 적는다. `CLAUDE.md`와 `GEMINI.md`는 포인터이므로 고치지 않는다.
- 상태가 바뀌면 옛 문장을 고치거나 지운다. 지난 출시와 지표는 `reports/`로 옮긴다.

---

*최종 갱신: 2026-12-29*
