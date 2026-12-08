# 작업 지시: macOS 1.1 — StoreKit 2 Pro 권한 + 페이월 + 오버레이 Pro 잠금

> 정책 정본: [../free-pro-boundary.md](../free-pro-boundary.md) §1-4, §2.1, §3(안 A), §4, §5. 이 문서와 충돌하면 정본을 따른다.
> 기준 브랜치: `Feature/macos-tester-overlay` (오버레이 HUD 구현·공용 선작업 커밋 포함). 작업 브랜치: `Feature/macos-pro-paywall`.

## 목표

macOS 메뉴 막대 앱에서 **테스터 오버레이 HUD 전체를 Pro로 잠그고**(안 A), StoreKit 2로 `pro.mac.lifetime`(Mac 전용) 또는 `pro.lifetime`(전체 기기 번들)을 사서 풀 수 있게 한다. 기존 무료 기능(메뉴 막대 배터리·알림·자동 실행·일반 테스터 창)은 절대 잠그지 않는다.

## 이미 끝난 선작업 (건드리지 말 것)

- `ProductIDs.plist`에 `iosLifetime`(`pro.ios.lifetime`), `macLifetime`(`pro.mac.lifetime`) 키 추가, macOS 타깃 Resources에 등록 완료.
- `Controllers/AchaCharge.storekit`에 `pro.ios.lifetime`($4.99) · `pro.mac.lifetime`($4.99) 추가, `pro.lifetime`은 $6.99.
- `project.pbxproj`에 `Controllers-macOS/MacStoreManager.swift`, `Controllers-macOS/MacPaywallView.swift`가 macOS 타깃 Sources로 **이미 등록**되어 있고 빈 스텁 파일이 있다. 이 두 파일에 구현한다.
- **`project.pbxproj`, `ProductIDs.plist`, `AchaCharge.storekit`, iOS 타깃(`Controllers/Controllers/`) 파일은 수정 금지.** 다른 워커가 iOS 쪽을 동시에 고친다. 새 파일이 꼭 필요하면 만들지 말고 위 두 파일 안에 넣는다.

## 구현 범위

1. **`MacStoreManager`** (`@MainActor final class: ObservableObject`, 싱글톤 `shared`)
   - `ProductIDs.plist`를 `PropertyListDecoder`로 읽는다(macOS 타깃 전용 디코딩 struct를 이 파일 안에 정의; iOS `ProductIdentifiers`를 공유하지 않음). 상품 ID 하드코딩 금지.
   - `@Published private(set) var isProActive: Bool`: `Transaction.currentEntitlements`에서 검증된 트랜잭션 중 `pro.lifetime` · `pro.mac.lifetime` · 구독 3종(`subscriptions`) 하나라도 있으면 true. **`pro.ios.lifetime`은 macOS Pro를 열지 않는다.** `revocationDate != nil`은 제외.
   - `@Published private(set) var products: [Product]`: `Product.products(for: [macLifetime, lifetime])` 결과. ASC에 아직 `pro.mac.lifetime`이 없으면 빈 상품은 빠지고 있는 카드만 표시돼야 한다.
   - `purchase(_:)` → `product.purchase()`, `.verified`면 `finish()` 후 권한 갱신. `.userCancelled`/`.pending`는 오류 없이 처리.
   - `restore()` → `AppStore.sync()` 후 권한 갱신, 복원 결과(성공/없음/오류) 반환.
   - 앱 시작 시 `Transaction.updates` 관찰 Task 시작(`MacAppDelegate.applicationDidFinishLaunching`), 권한 갱신.
   - DEBUG 전용 강제 Pro 실행 인자 `-ACMacPro YES`(스크린샷·QA용)를 지원한다.
2. **`MacPaywallView`** (SwiftUI, Charcoal/Mint `MacTheme` 사용)
   - 헤더: 게임 위 반투명 오버레이 혜택 3줄(투명도 0~100%, 클릭 투과, 전체 화면 위 상시 표시). 기존 `MacTesterOverlayView`를 작게 띄운 시각 미리보기를 넣으면 좋다.
   - **카드 2개**: `Mac용 Pro` (`pro.mac.lifetime`) / `전체 기기 Pro — iPhone · iPad · Mac` (`pro.lifetime`, 추천 배지). 가격은 `product.displayPrice`만. 번들 카드에 "개별 구매 합계 대비 N% 할인" 문구 — 합계는 `pro.mac.lifetime.price × 2`(iOS 전용가와 같다는 정책 전제)로 계산하고 Mac 상품이 없으면 할인 문구를 숨긴다.
   - 한 줄 안내: "다른 기기에서도 쓰려면 처음부터 전체 기기 Pro가 유리해요" (비소모성은 차액 업그레이드 없음).
   - **구매 복원** 버튼, **이용약관** `https://dy-solution.kr/terms.html`, **개인정보처리방침** `https://dy-solution.kr/privacy.html#acha-charge` 링크 필수(App Review 3.1.1).
   - 문구는 기존 macOS 관례대로 `MacCopy.isKorean` 분기(ko/en)로 작성한다.
   - 별도 창(시트 또는 `NSWindow` 호스팅)으로 띄운다. 메뉴 막대 팝오버가 닫혀도 결제 시트가 사라지지 않게 한다.
3. **오버레이 Pro 잠금** (`MenuBarContentView.swift`, `MacTesterOverlayPanel.swift`)
   - `!isProActive`: 오버레이 카드에 `PRO` 배지, 토글을 켜려 하면 오버레이 대신 페이월을 연다. 투명도·크기·클릭 투과 컨트롤은 보이지 않는다.
   - `isProActive`: 지금과 동일하게 동작.
   - `MacOverlayManager.restoreIfNeeded()`는 권한 확인이 끝난 뒤 `isProActive == true`일 때만 이전 상태를 복원한다.
   - Pro가 풀린 상태에서 권한이 사라지면(환불 등) 떠 있던 오버레이를 닫는다.
   - 팝오버 하단(또는 Pro 섹션)에 `Pro 업그레이드` / `구매 복원` 진입점, Pro면 "Pro 이용 중" 표시.
4. macOS 스킴 `Controllers-macOS.xcscheme`의 Run 액션 StoreKit Configuration을 `AchaCharge.storekit`으로 지정(로컬 테스트용, 이 파일은 수정 가능).
5. `docs/free-pro-boundary.md` §5 체크리스트에서 끝낸 항목을 `[x]`로 표시. 다른 문서는 수정하지 않는다.

## 완료 증거 (모두 필요)

- `xcodebuild build -project Controllers/Controllers.xcodeproj -scheme Controllers-macOS -destination 'platform=macOS' -configuration Debug CODE_SIGNING_ALLOWED=NO` → `BUILD SUCCEEDED`
- `python3 scripts/release_preflight_macos.py --local` exit 0
- `swift test --package-path Controllers/ControllerKit` 통과 (패키지는 수정하지 않더라도 확인)
- 앱을 Debug로 실행해 무료 상태(오버레이 잠금·페이월 표시)와 `-ACMacPro YES` 상태(오버레이 정상 동작) 스크린샷 각 1장 이상을 `/private/tmp`가 아닌 워크트리 밖 경로로 남기고 경로를 보고. 실행이 불가능하면 이유를 보고.
- 커밋 메시지 스코프 `feat(macOS):`, 한국어. 푸시는 하되 **PR 생성·머지는 하지 않는다** (코디네이터가 합친다).

실패 판정: 위 빌드·프리플라이트 중 하나라도 실패하면 Task 실패로 보고한다.
