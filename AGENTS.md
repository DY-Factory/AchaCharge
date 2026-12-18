# AGENTS.md

> AchaCharge 프로젝트의 에이전트 공용 지침(Single Source of Truth). 특정 AI 도구(Claude Code, Codex, Antigravity/Gemini 등)에 의존하지 않으며, 모든 에이전트와 개발자가 작업 전에 이 문서와 [MEMORY.md](MEMORY.md)를 기준으로 삼습니다.

## 프로젝트 개요

**AchaCharge** ("아차! 충전 까먹었다")는 무선 게임 컨트롤러의 배터리 잔량·충전 시기를 알려 주고, 버튼·스틱·트리거 입력을 점검할 수 있는 크로스플랫폼(iOS · Android) 앱입니다.

- **홈 화면 표시명**: ko `아차 충전 !` / en `Ah Charge!` / ja `忘れないで！`
- **핵심 기능**: 컨트롤러 배터리 모니터링 · 버튼/스틱/트리거 입력 테스터(PlayStation/Xbox 배치) · 백그라운드 저전력 알림(기준값 10/20/30/50%) · 홈 화면 위젯 · Live Activity/Dynamic Island(iOS 16.1+) · iOS Pro 평생 구매·기존 구독 지원 · 보상형 광고 Pro 이용권(iOS)
- **워크스페이스 구성** (`AchaCharge-Workspace/`):
  - `AchaCharge/` — iOS(주 저장소, Xcode 프로젝트 `Controllers`)
  - `../AchaCharge-android/` — 독립 Kotlin Android 저장소 ([Android AGENTS.md](../AchaCharge-android/AGENTS.md))
  - `../AchaCharge-store/` — App Store ASO 기준 문서(`aso-asis.md`, `aso-tobe.md`) 및 스크린샷 자료
- **지원 OS (iOS)**: 앱/위젯 iOS 15.0+, 테스트 타깃 16.4, Live Activity 16.1+ 런타임 가드. macOS 메뉴 막대 앱(14.1+, iOS와 같은 번들 ID의 유니버설 앱)
- **외부 의존성 (iOS)**: SwiftyStoreKit 0.16.4, Google Mobile Ads 13.x, Google UMP 3.x (모두 SPM) + 로컬 패키지 `ControllerKit`
- **지원 컨트롤러**: Sony PlayStation DualSense 공식 지원. 테스터 탭은 Xbox 컨트롤러 연결 시 Xbox 배치로 표시 (`ControllerKit` `Controller.layout`)

운영·스토어·출시 이력 및 최신 지표는 [MEMORY.md](MEMORY.md)를 참조하세요.

## 필수 문서 지도

| 문서 | 역할 |
|---|---|
| [AGENTS.md](AGENTS.md) | 빌드/테스트 명령, 코드 컨벤션, 브랜치 정책, 작업 규칙 (본 문서) |
| [MEMORY.md](MEMORY.md) | 스토어 ID, 출시 현황, 수익/광고 설정, 지표 스냅샷, 미해결 운영 항목 |
| [ARCHITECTURE.md](ARCHITECTURE.md) | 아키텍처 의사결정 기록(ADR-lite) 및 트레이드오프 |
| [DESIGN.md](DESIGN.md) | Charcoal/Mint 디자인 토큰, 화면 규칙, 이미지 출처, 검증 기준 |
| [docs/index.md](docs/index.md) | 전체 문서 카탈로그 및 문서 작성 컨벤션 |
| [reports/](reports/) | 시장·수요·지표·BM 분석 리포트 |
| [../AchaCharge-android/AGENTS.md](../AchaCharge-android/AGENTS.md) | Android 저장소 빌드/테스트 및 기능 대응 규칙 |

> `CLAUDE.md`와 `GEMINI.md`는 도구 호환성을 위한 얇은 포인터입니다. 프로젝트 규칙을 수정할 때는 **반드시 `AGENTS.md`만 수정**하세요.

## 빌드 / 실행 / 테스트 (iOS)

Tuist 미사용. `Controllers/Controllers.xcodeproj`를 사용하며 패키지는 Xcode SPM 통합으로 관리합니다.

```bash
open Controllers/Controllers.xcodeproj

# CLI 빌드 (iOS, CI와 동일)
xcodebuild build -project Controllers/Controllers.xcodeproj -scheme Controllers \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -configuration Debug \
  CODE_SIGNING_ALLOWED=NO

# CLI 빌드 (macOS, CI와 동일)
xcodebuild build -project Controllers/Controllers.xcodeproj -scheme Controllers-macOS \
  -destination 'platform=macOS' -configuration Debug \
  CODE_SIGNING_ALLOWED=NO

# 화면 UI 테스트 (Controllers-UI)
xcodebuild test -project Controllers/Controllers.xcodeproj -scheme Controllers-UI \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -collect-test-diagnostics never CODE_SIGNING_ALLOWED=NO

# 로컬 패키지 ControllerKit 단위 테스트
swift test --package-path Controllers/ControllerKit
```

### Scheme 목록 (shared)

| Scheme | 용도 |
|---|---|
| `Controllers` | 메인 iOS 앱 |
| `Controllers-UI` | 화면 UI 테스트 (fixture 기반 배터리·설정·테스터·Pro 진입 검증) |
| `ControllersWidgetExtension` | 홈 화면 위젯 + Live Activity |
| `Controllers-macOS` | macOS 메뉴 막대 앱 (실시간 배터리·우측 상단 푸시 알림·컨트롤러 테스터) |

- 기존 `ControllersTests`는 `Controllers` scheme에 등록되어 있지 않습니다. 화면 검증은 `Controllers-UI`, 패키지 검증은 `ControllerKit` 테스트를 사용합니다.
- 백그라운드 알림 테스트 (LLDB, 앱 일시정지 상태에서):
  `e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"com.controller.battery"]`
- DEBUG 실행 인자 ([ScreenshotFixture.swift](Controllers/Controllers/Sources/Debug/ScreenshotFixture.swift)):
  - `-ACScreenshot YES`: 시작 팝업·광고 생략, 실제 컨트롤러 이벤트 무시
  - `-ACMockBattery 0.42` (`-1`이면 배터리 정보 없음), `-ACMockCharging YES`, `-ACMockVendor "<이름>"` (Xbox 포함 시 Xbox 배치), `-ACTab controller|tester|setting`, `-ACPaywall YES`, `-ACMockInput YES`, `-ACMockLiveActivity YES`
  - `-ACReviewTest YES`: 평가 요청 쿨다운(`REVIEW_NEXT_ALLOWED_DATE`)을 지우고 `batteryChecked` 모먼트를 한 번 실행. `-ACScreenshot` 없이 실행해야 시작 흐름이 끝나 시트가 뜬다. 로그 `Review requested (moment: batteryChecked)` 확인
  - `-ACScreenshot YES`는 모든 자동 평가 요청을 막는다(`-ACMockInput YES` 테스터 입력이 점검 완료 문턱 6개를 넘어도 요청하지 않음)
- `-ACProPassUsed <n>` (DEBUG): 키체인의 광고 이용권 사용 횟수를 n으로 맞춘다(0이면 초기화, 최대 5). 시뮬레이터에서 키체인을 쓰려면 `CODE_SIGN_IDENTITY=- CODE_SIGNING_ALLOWED=YES`로 빌드한다.
- DEBUG 빌드 설정 화면의 **[DEBUG] Sandbox 환불 요청** 행(`settings.debugRefund`): iOS Pro를 여는 최근 거래로 `Transaction.beginRefundRequest` 창을 띄운다. 출시 빌드에는 없다.

### Sandbox 결제 테스트 (실기기)

- **빌드**: 개발 서명 Debug 빌드를 `devicectl`로 설치하면 실제 Sandbox를 쓴다. scheme의 StoreKit 설정 파일은 Xcode에서 실행할 때만 적용된다. 설치하면 기기의 App Store 버전을 덮어쓰니 테스트 뒤 App Store에서 다시 받는다.
- **계정**: ASC 사용자 및 액세스 → Sandbox 테스트 계정을 쓴다(예: `achacharge.sbx1210@test.com`, 대한민국). 암호는 저장소에 쓰지 말고 macOS 키체인(`security find-generic-password -s achacharge-sandbox -a <이메일> -w`)에 둔다. 테스트 계정 암호는 에이전트가 직접 입력해도 된다. 본인 실제 Apple 계정 암호·기기 암호·Face ID/Touch ID는 사용자에게 넘긴다.
  - 본인 Apple 계정을 Sandbox에 쓰면 ASC에서 구매 내역을 지울 수 없다. 반복 테스트는 테스트 계정 + ASC '구입 내역 지우기'로 한다.
  - 계정 전환: iPhone은 설정 → 개발자 → 샌드박스 Apple 계정, Mac은 App Store → 설정 → 샌드박스 계정 '로그아웃'(바로 위 실제 App Store 계정 로그아웃과 혼동 금지).
  - Mac에서 새 테스트 계정으로 처음 로그인하면 이중 인증 설정을 요구할 수 있다(가짜 이메일로는 코드 수신 불가 → 사용자가 전화번호로 인증).
- **알려진 Sandbox 현상(앱 버그 아님)**:
  - Sandbox 로그인 전에는 결제 화면 가격이 미국 스토어(US$)로 나온다. 로그인 후 현지 통화로 바뀐다.
  - Mac 결제 시트의 구입 버튼은 앱 창이 다른 창 뒤에 있으면 그려지지 않는다. Touch ID 창은 합성 입력을 받지 않는다.
  - 환불 요청은 제출 직후 반영되지 않고 수 분(관측 2~7분) 뒤 권한이 빠진다. 환불된 비소모성 상품은 다시 살 수 있다.
- **확인 항목**: 상품별 구매 → 즉시 Pro, 재실행·재설치 후 유지, 구매 복원 문구("구매를 복원했어요."), iOS 전용 구매 계정이 Mac에서 무료로 남는지(Mac 구매 복원 시 "Mac에서 쓸 수 있는 구매 내역이 없어요."), 환불 후 Pro 해제.

### CI

[.github/workflows/ios.yml](.github/workflows/ios.yml) — `main`/`develop` push·PR 시 `macos-15`(Xcode 16+)에서 iOS(`Controllers` + `release_preflight.py --local`)와 macOS(`Controllers-macOS` + `release_preflight_macos.py --local` + `ControllerKit` 단위 테스트) 2개 job을 병렬로 검증.

### 주요 식별자 (요약)

| 항목 | 값 |
|---|---|
| iOS 메인 번들 ID / App Group | `com.arex.achaCharge` / `group.arex.achaCharge` |
| iOS 위젯 번들 ID | `com.arex.achaCharge.widget` |
| macOS 번들 ID | `com.arex.achaCharge` (iOS와 유니버설 앱) |
| IAP 상품 ID ([ProductIDs.plist](Controllers/Controllers/Supporting%20Files/ProductIDs.plist)) | 전체 기기 평생 `pro.lifetime`, iPhone·iPad 전용 `pro.ios.lifetime`, Mac 전용 `pro.mac.lifetime`, 기존 구독 `weekly`, `monthly.10percent`, `yearly.25percent` |
| ASC API 키 | Key ID `8WZHQN99ST`, 키 파일 `~/.appstoreconnect/private_keys/AuthKey_8WZHQN99ST.p8` (Issuer ID와 JWT 생성은 `scripts/release_preflight.py`의 `make_asc_jwt()` 재사용) |
| BG Task ID | `com.controller.battery` |

스토어 ID·AdMob ID·Android 식별자는 [MEMORY.md](MEMORY.md) 참조.

## 디렉토리 구조 (iOS)

```text
.
├── .github/workflows/ios.yml               # CI (빌드 전용)
├── Controllers/                            # Xcode 프로젝트 루트
│   ├── Controllers.xcodeproj
│   ├── ControllerKit/                      # 로컬 SPM 패키지 (GameControllerManager, ControllerInput)
│   ├── Controllers/                        # 메인 앱 타깃
│   │   ├── Applications/                   # AppDelegate (BGTask·IAP), SceneDelegate (루트 뷰·런치 플로우)
│   │   ├── Sources/
│   │   │   ├── AppTheme.swift              # Charcoal/Mint 테마 토큰
│   │   │   ├── MainTabView.swift           # 고정 3탭 바 (Controller / Tester / Setting)
│   │   │   ├── Controller/                 # ControllerView, ControllerModel, ProgressBarView
│   │   │   ├── Tester/                     # TesterView, TesterModel, SubViews/
│   │   │   ├── Setting/                    # SettingViewController (SwiftUI 호스트), IAPOnboardingViewController (UIKit), InfoView
│   │   │   ├── Models/                     # StoreKitManager, FetchGameControllerOperation, LiveActivityManager, RewardedPassManager, AdConsentManager, ProPromotionManager, WidgetSharedState
│   │   │   ├── Debug/                      # ScreenshotFixture
│   │   │   ├── Component/                  # ImageButton
│   │   │   └── Extensions/                 # StringKey+, UserDefaults+, String+(localized), UIColor+
│   │   └── Supporting Files/               # Info.plist, ProductIDs.plist, Assets, 9개 언어 .lproj
│   ├── ControllersWidget/                  # 위젯 타깃 (홈 위젯 + ControllerLiveActivity)
│   ├── Controllers-macOS/                  # macOS 메뉴 막대 앱 (테스터·오버레이 HUD·StoreKit 2 Pro)
│   ├── ControllersTests/                   # IAP 단위 테스트
│   └── ControllersUITests/                 # 화면 UI 테스트
├── AGENTS.md                               # 에이전트 공용 지침 (본 문서)
├── MEMORY.md                               # 프로젝트 공용 운영 메모리
├── CLAUDE.md / GEMINI.md                   # 도구 호환 포인터
├── ARCHITECTURE.md                         # 아키텍처 의사결정 기록
├── DESIGN.md                               # 디자인 토큰·화면 규칙
├── docs/                                   # 문서 인덱스·스토어 메타 초안·일러스트 프롬프트
└── reports/                                # 시장·지표·BM 분석 리포트
```

## 코드베이스 컨벤션

### UI 프레임워크 & 상태 관리
- **메인 앱은 SwiftUI 기반** (`SceneDelegate` → `UIHostingController(rootView: MainTabView())`). 신규 화면은 SwiftUI로 작성합니다. 최소 iOS 15이므로 iOS 16+/17+ API(`NavigationStack`, `@Observable` 등)는 `#available` 가드 필수.
- `SettingViewController`는 SwiftUI `SettingsContent`를 호스팅하며 모달(구매·복원·정보)을 연결합니다. `IAPOnboardingViewController`는 UIKit 유지 중.
- 상태 관리는 화면별 `ObservableObject` + `@Published`(`ControllerModel`, `TesterModel`)와 `GameControllerManager` delegate(`addDelegate(_:)` 다중, `inputDelegate` 단일).
- DI 컨테이너 없이 싱글톤 패턴 유지 (`GameControllerManager.shared`, `StoreKitManager.shared`, `LiveActivityManager.shared`, `RewardedPassManager.shared`, `AdConsentManager.shared`, `ProPromotionManager.shared`).

### 영속화 & 위젯 공유
- **`UserDefaults.shared`** (`group.arex.achaCharge`): 위젯과 공유하는 컨트롤러 상태·알림 기준값. 쓰기는 [WidgetSharedState.swift](Controllers/Controllers/Sources/Models/WidgetSharedState.swift) 한곳으로 통일.
- **`UserDefaults.standard`**: 유료 구매 권한 캐시(`IS_SUBSCRIBED`), 광고 이용권 만료(`PRO_PASS_EXPIRATION`), 연결 카운트, 리뷰 요청 상태.
- 키는 모두 `StringKey` 네임스페이스에 정의.
- `PrivacyInfo.xcprivacy`(앱 `CA92.1`+`1C8F.1`, 위젯 `1C8F.1`): required reason API 추가 시 앱·위젯 양쪽을 함께 갱신.
- 시뮬레이터에서 App Group 공유 확인 시 `CODE_SIGN_IDENTITY=- CODE_SIGNING_ALLOWED=YES` 필요. 위젯 → 앱 통신/푸시 발송 재도입 금지.

### IAP · 광고 · 평가 요청
- **IAP**: 구매는 SwiftyStoreKit(SK1), 평생 구매·기존 구독 판정, 복원·현지 가격은 StoreKit 2([StoreKitManager.swift](Controllers/Controllers/Sources/Models/StoreKitManager.swift)). 상품 ID 하드코딩 금지(`ProductIDs.plist` 사용), 가격 하드코딩 금지(`Product.displayPrice` 사용). 유료 권한 판정은 반드시 **`PremiumAccess.isActive`** 사용. 상품이 여는 기기 범위는 ID 규칙(`pro.all.*`/`pro.ios.*`/`pro.mac.*`, `ProductScope`)으로 정하고, 결제 화면 카드 구성은 `PaywallConfig.json`(원격 `https://dy-solution.kr/config/achacharge/paywall.json`)을 따른다 ([docs/free-pro-boundary.md](docs/free-pro-boundary.md) §4.4).
- **광고 (AdMob)**: `!PremiumAccess.isActive` 사용자에게만 노출.
  - 시작 시 알림 권한 응답과 StoreKit 권한 갱신 후 Pro 소개를 허용한다. 앱 오프닝 광고는 1.3.0에서 제거했다.
  - 사용자가 보상형 광고 버튼을 누르면 UMP 동의 → ATT → SDK 시작 → 광고 로드 순으로 진행한다.
  - DEBUG 빌드는 Google 테스트 광고 단위 사용. 실제 광고 단위로 클릭 금지.
- **평가 요청**: App Store / Google Play 정책 준수 필수(리뷰 보상 제공 금지, 부정 리뷰 차단/게이팅 금지, 시스템 리뷰 API + 명시적 사용자 주도 평가 버튼만 사용).

### 로컬라이제이션 & 디자인
- **9개 언어 필수**: `ko`, `en`, `ja`, `es`, `pt-BR`, `ru`, `tr`, `fr`, `de` (`Localizable.strings` + 위젯 `.lproj`). 신규 사용자 노출 문구는 반드시 9개 언어 모두 추가하고 키 집합을 `ko`와 일치시킵니다. 하드코딩 금지.
- **컬러 & 다크모드**: Charcoal/Mint 토큰(`AppTheme.swift`, `Assets.xcassets`, `DESIGN.md`) 준수, 신규 컬러는 Light/Dark 모두 정의.
- **알려진 오타(임의 수정 금지, 별도 리팩토링 분리)**: `MainTabView.TabType.controlelr`, `GameControllerManager.getControlelrInfo()`.

## 브랜치 및 출시 정책

1. **`develop`이 통합 브랜치**(GitHub 기본 브랜치). 작업 브랜치는 `Feature/*`, `fix/*`, `docs/*` → `develop` PR.
2. **브랜치 prefix 대소문자 혼용 금지**: macOS 파일시스템 대소문자 미구분 이슈 때문에 반드시 `Feature/` 사용(`feature/` 금지). 커밋 메시지는 플랫폼 스코프(`feat(iOS):`, `feat(macOS):`, `fix(ControllerKit):`)를 명시해 플랫폼별 변경 이력을 구분합니다.
3. **플랫폼별 독립 버전 & 공용 패키지 규칙**:
   - iOS(`Controllers` + 위젯)와 macOS(`Controllers-macOS`)는 **`MARKETING_VERSION`과 빌드 번호(`CURRENT_PROJECT_VERSION`)를 독립 관리**합니다.
   - 공용 패키지 `ControllerKit`을 수정할 때는 반드시 **iOS 빌드 + macOS 빌드 + `swift test --package-path Controllers/ControllerKit`** 3가지를 모두 확인합니다.
4. **플랫폼별 출시 트리거 분리 (Xcode Cloud 충돌 방지)**:
   - **iOS 출시**: `develop` → `release` fast-forward push → Xcode Cloud `pre-release` 워크플로가 자동 아카이브·ASC 업로드.
   - **macOS 출시**: `release` 브랜치를 건드리지 않고(불필요한 iOS Xcode Cloud 빌드 방지) `develop`에서 `Controllers-macOS` Release 아카이브·ASC 업로드(또는 추후 전용 `release/macos` 워크플로 사용).
     - `xcodebuild archive -scheme Controllers-macOS -configuration Release -destination 'generic/platform=macOS' DEVELOPMENT_TEAM=FL4QTRRKMD -allowProvisioningUpdates` 후 `xcodebuild -exportArchive`(ExportOptions: `method=app-store-connect`, `destination=upload`)로 업로드한다. 두 명령 모두 `-authenticationKeyPath/-authenticationKeyID/-authenticationKeyIssuerID`를 준다(zsh에서는 변수 하나에 담으면 인자가 안 쪼개지므로 bash 배열 사용).
   - **출시 방식**: 버전의 `releaseType`은 `MANUAL`로 두고 심사 통과 후 직접 출시한다.
   - **심사 제출 주의 (ASC)**:
     - 플랫폼당 동시에 심사 중인 제출은 **최대 2건**이다. 인앱 상품 단독 제출이 칸을 차지하면 버전 제출이 `MAX_IN_REVIEW_SUBMISSIONS_PER_PLATFORM_LIMIT_REACHED`로 막힌다.
     - 이미 승인된 IAP가 있는 앱은 버전 페이지에 'IAP 연결' 섹션이 없다. 새 IAP는 각 상품 페이지의 **'심사에 추가'**로 해당 플랫폼의 버전 제출 초안에 넣어 버전과 함께 제출한다(API `inAppPurchaseSubmissions`·`reviewSubmissionItems`로는 초안에 넣을 수 없음).
     - Mac 전용 상품을 iOS 제출에 함께 넣었다면 심사 메모에 "macOS 앱에서만 판매"라고 적는다.
     - 버전 제출은 API로 가능하다: `POST /v1/reviewSubmissions`(platform) → `POST /v1/reviewSubmissionItems`(appStoreVersion) → `PATCH submitted=true`.
     - 거절 후 재제출(API): 문제를 고친 뒤 `PATCH /v1/reviewSubmissionItems/<id>` `resolved=true`(항목 `REJECTED`→`READY_FOR_REVIEW`) → 같은 제출에 `PATCH submitted=true`. 항목을 풀지 않으면 "Version is not ready to be submitted yet" 409가 난다.
     - 심사 대기 중 설명을 고치려면 제출 취소(API): `PATCH /v1/reviewSubmissions/<id>` `canceled=true` → 버전이 `DEVELOPER_REJECTED`로 풀린다. 함께 낸 IAP는 `READY_TO_SUBMIT`으로 빠진다. 새 제출 초안에 버전을 API로 넣은 뒤, IAP 상품 페이지 '심사에 추가' 메뉴에서 그 '<플랫폼> 제출 초안'을 고르면 다시 들어간다. 항목 수가 취소 전과 같은지 확인하고 `submitted=true`.
     - **앱 설명에 약관 링크 필수(모든 플랫폼·로케일)**: 앱 레코드에 승인된 자동 갱신 구독(`weekly` 등, 기존 구독자 보호용으로 유지 중)이 있어서, 결제를 붙인 버전의 설명에 이용 약관(EULA) 링크가 없으면 3.1.2 자동 거절된다(macOS 1.1, 2026-12-10). iOS 1.5.0도 2026-12-14에 9개 언어 설명에 EULA 줄을 넣어 다시 제출했다(`docs/store-listing.md`). 설명 끝에 개인정보 처리방침·`https://dy-solution.kr/terms.html`·Apple 표준 EULA 링크를 둔다.
5. **App Store 심사 제출 전 필수 프리플라이트 린트 (iOS / macOS 분리)**:
   - **iOS (`scripts/release_preflight.py`)**: 제출 전 `python3 scripts/release_preflight.py --local --asc <version>` **exit 0** 확인 필수.
     - `MARKETING_VERSION` 4곳 일치 및 UI 테스트 버전 어서션 일치
     - 9개 언어 `Localizable.strings` 문법(`plutil -lint`), 키 100% 일치, Swift `.localized` 리터럴 누락 0건
     - ASC 9개 로케일(`ko`, `en-US`, `ja`, `es-MX`, `pt-BR`, `ru`, `tr`, `fr-FR`, `de-DE`) 모두 `whatsNew` 작성 완료
     - ASC 9개 로케일 모두 **`APP_IPHONE_67`(iPhone 6.9")** AND **`APP_IPAD_PRO_3GEN_129`(iPad 13")** 스크린샷 최소 3장 이상 `COMPLETE`
     - 구형 레거시 세트(`APP_IPAD_PRO_129`)에 옛날 스크린샷 잔류 0건
     - 연결된 빌드의 `VALID` 상태 및 수출 규정(`usesNonExemptEncryption`) 설정 완료
   - **macOS (`scripts/release_preflight_macos.py`)**: 제출 전 `python3 scripts/release_preflight_macos.py --local --asc <version> --require-build` **exit 0** 확인 필수(`LSUIElement`, Bluetooth/USB sandbox entitlements, `APP_DESKTOP` 16:10 스크린샷, 빌드 `VALID`).
6. **심사 통과 후 마무리 & 플랫폼별 Git 태그**:
   - `release` (또는 macOS 단독 배포 시 `develop`) → `main` PR 머지
   - 플랫폼 접두사 annotated tag 생성·푸시: iOS는 `ios-<version>` (예: `ios-1.4.1`, 기존 `1.4.0` 호환), macOS는 `macos-<version>` (예: `macos-1.0.0`)
   - 머지된 작업 브랜치 삭제, `MEMORY.md` 갱신.

### 진행 중 출시 (2026-12-14 기준)

| 플랫폼 | 버전 (빌드) | 상태 | 포함 |
|---|---|---|---|
| iOS | 1.5.0 (26) | 12-14 설명 9개 언어에 Apple 표준 EULA 링크를 넣으려고 제출 취소 → IAP 2개와 함께 재제출, 심사 대기, 수동 출시 | 2-카드 페이월(`pro.ios.lifetime`·`pro.lifetime`), 복원 전용 문구, IAP `pro.ios.lifetime`·`pro.mac.lifetime` 함께 제출 |
| macOS | 1.1 (2) | 12-10 3.1.2 자동 거절(설명에 약관 링크 없음) → 설명 ko·en-US에 약관·EULA 링크 추가 후 재제출 → 12-14 취소 후 다시 제출, 심사 대기, 수동 출시 | 테스터 오버레이 HUD(Pro), Mac용 Pro·전체 기기 Pro 페이월, 지원 URL `https://dy-solution.kr/support.html` |

- 두 버전 모두 Sandbox 실기기 테스트 통과(구매·복원·재설치·iOS 전용 구매의 Mac 무료 유지·환불).
- 두 앱이 모두 판매되면 `pro.lifetime` 가격을 $6.99 / ₩8,800으로 올린다(사용자 승인 후).
- 출시 후: `release` → `main` 머지, 태그 `ios-1.5.0`·`macos-1.1`, 이 표 정리.
7. **로컬 미커밋 변경 보호**: 작업 시작 전 항상 `git status`를 확인하고, 지시받지 않은 기존 미커밋 변경을 되돌리거나 덮어쓰지 마세요.

---

*최종 갱신: 2026-12-14*
