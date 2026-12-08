# 작업 지시: iOS 1.5 — `pro.ios.lifetime` 권한 + 2-카드 페이월

> 정책 정본: [../free-pro-boundary.md](../free-pro-boundary.md) §1-4, §2.2, §4. 이 문서와 충돌하면 정본을 따른다.
> 기준 브랜치: `Feature/macos-tester-overlay` (공용 선작업 커밋 포함). 작업 브랜치: `Feature/ios-pro-two-tier`.

## 목표

iOS 페이월을 **카드 2개**(`iPhone · iPad Pro` = `pro.ios.lifetime` / `전체 기기 Pro — iPhone · iPad · Mac` = `pro.lifetime`, 추천 배지)로 바꾸고, `pro.ios.lifetime`도 iOS Pro 권한으로 인정한다. 기존 구매자(`pro.lifetime`, 구독 3종)의 권한은 그대로 유지한다.

## 이미 끝난 선작업 (건드리지 말 것)

- `ProductIDs.plist`에 `iosLifetime`(`pro.ios.lifetime`), `macLifetime`(`pro.mac.lifetime`) 키 추가 완료.
- `Controllers/AchaCharge.storekit`에 두 상품 추가, `pro.lifetime`은 $6.99.
- **`project.pbxproj`, `ProductIDs.plist`, `AchaCharge.storekit`, `Controllers/Controllers-macOS/` 파일은 수정 금지.** 다른 워커가 macOS 쪽을 동시에 고친다. **새 Swift 파일을 만들지 말고** 기존 파일 안에서 구현한다(프로젝트 파일 충돌 방지).

## 구현 범위

1. **`ProductIdentifiers.swift`**: `iosLifetime`, `macLifetime` 필드 추가. iOS 권한 판정용 ID 집합 = `lifetime` + `iosLifetime` + `subscriptions` (**`macLifetime`은 iOS Pro를 열지 않는다**). 페이월 판매 대상 = `[iosLifetime, lifetime]`.
2. **`StoreKitManager.swift`**: `refreshSubscriptionStatus()`가 위 iOS 권한 집합으로 판정. `displayPrices()`가 두 상품 가격을 모두 돌려주고, 할인 계산용 `Decimal` 가격도 얻을 수 있게 한다. 기존 `lifetimeProductID`를 쓰는 다른 호출부가 깨지지 않게 정리한다. 유료 권한 판정은 계속 `PremiumAccess.isActive`만 사용.
3. **`IAPOnboardingViewController.swift`** (UIKit 유지):
   - 기존 `lifetimeCard`를 카드 2개로. 기본 선택은 번들(`pro.lifetime`) 카드, 추천 배지 표시. 선택한 카드의 상품을 `SwiftyStoreKit.purchaseProduct`로 구매(기존 구매·완료 흐름 재사용).
   - 번들 카드에 "개별 구매 합계 대비 N% 할인" — 합계는 `pro.ios.lifetime` 가격 × 2(Mac 전용가와 같다는 정책 전제)로 계산, 가격·할인율 하드코딩 금지. `pro.ios.lifetime`을 StoreKit에서 못 받으면(ASC 미등록 상태) **번들 카드만** 보이고 할인 문구는 숨긴다.
   - 한 줄 안내: "Mac에서도 쓰려면 처음부터 전체 기기 Pro가 유리해요".
   - 기존 접근성 식별자 `paywall.purchase` 유지, 카드에 `paywall.card.ios` / `paywall.card.bundle` 식별자 추가.
   - 페이월 미리보기(잠금 화면·Dynamic Island 카드)·보상형 광고 버튼·복원·약관 링크는 유지. 작은 화면(iPhone SE)·iPad·Dynamic Type 큰 글씨에서 잘리지 않게 한다(스크롤 허용).
4. **로컬라이제이션**: 새 문구는 9개 언어(`ko`, `en`, `ja`, `es`, `pt-BR`, `ru`, `tr`, `fr`, `de`) `Localizable.strings` 모두에 추가, 키 집합을 `ko`와 일치. 하드코딩 금지.
5. **DEBUG fixture**: `-ACPaywall YES`로 2-카드 페이월이 바로 보이는지 확인. 필요하면 `ScreenshotFixture.swift`만 보완.
6. **UI 테스트**: `ControllersUITests`의 기존 페이월 검증이 있으면 2-카드 구조에 맞게 갱신(새 테스트 파일 생성 금지 — 기존 파일에 추가).
7. `docs/free-pro-boundary.md`는 수정하지 않는다.

## 완료 증거 (모두 필요)

- `xcodebuild build -project Controllers/Controllers.xcodeproj -scheme Controllers -destination 'generic/platform=iOS Simulator' -configuration Debug CODE_SIGNING_ALLOWED=NO` → `BUILD SUCCEEDED`
- `python3 scripts/release_preflight.py --local` exit 0 (버전은 올리지 않는다. 버전 불일치 외 오류 0건)
- `xcodebuild test -project Controllers/Controllers.xcodeproj -scheme Controllers-UI -destination 'platform=iOS Simulator,name=iPhone 16 Pro' -collect-test-diagnostics never CODE_SIGNING_ALLOWED=NO` 통과
- 시뮬레이터에서 `-ACScreenshot YES -ACPaywall YES`로 띄운 페이월 스크린샷(ko, en; iPhone 16 Pro + iPhone SE 또는 16e) 경로 보고. StoreKit 설정 파일이 스킴에 연결돼 있지 않아 가격이 안 뜨면 그 사실을 그대로 보고.
- 커밋 메시지 스코프 `feat(iOS):`, 한국어. 푸시는 하되 **PR 생성·머지는 하지 않는다** (코디네이터가 합친다).

실패 판정: 빌드·프리플라이트·UI 테스트 중 하나라도 실패하면 Task 실패로 보고한다.
