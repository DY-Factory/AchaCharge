# AchaCharge 무료(Free) vs 유료(Pro) 기능 경계 & 가격 정책

> iOS · iPadOS · macOS(유니버설 앱) 및 Android의 무료/유료 기능 경계와 3-SKU 상품 구성(`pro.ios.lifetime` · `pro.mac.lifetime` · 번들 `pro.lifetime`)과 가격을 정의하는 정본 문서(Single Source of Truth)입니다.
> 기존 BM 배경 분석은 [../reports/bm-strategy-2026-12.md](../reports/bm-strategy-2026-12.md), 라이브 수익화 현황은 [../MEMORY.md](../MEMORY.md)를 참조합니다.

---

## 1. 핵심 원칙

1. **무료(Free) = 즉시 체감 · 획득 · 리뷰 · 바이럴**
   - 앱을 열자마자 배터리 잔량 확인과 기본 버튼·스틱 입력 테스트가 막힘없이 동작해야 한다.
   - 무료 단계에서 긍정 모먼트(배터리 확인, 테스터 점검)를 만들어 평점·리뷰·입소문(공유 카드)을 확보한다.
2. **유료(Pro) = 게임 중 상시 HUD · 백그라운드 자동화 · 정밀 진단/리포트**
   - "한 번 확인하고 닫는" 수준을 넘어, **게임을 플레이하거나 방송/녹화하는 동안 계속 켜 두고 쓰는 파워 기능**과 **정밀 수치·기록 보관**에 지갑이 열린다.
3. **기존 무료 기능 후퇴 금지 (신뢰 & 심사 보호)**
   - 이미 스토어에 출시·제출된 버전에서 무료였던 기능(예: macOS 1.0의 메뉴 막대 배터리·알림·일반 테스터 창, iOS의 위젯·기본 테스터)은 뒤늦게 잠그지 않는다.
   - **신규 고부가가치 기능**(macOS 최상위 반투명 오버레이 HUD, 정밀 드리프트 진단·리포트 등)을 Pro에 추가해 가치와 가격을 함께 끌어올린다.
4. **기기별 Pro + 전체 기기 번들 (3-SKU, 2026-12-08 확정)**
   - `Controllers`(iOS/iPadOS)와 `Controllers-macOS`(macOS)는 동일한 번들 ID(`com.arex.achaCharge`, App ID `6450749898`)의 **유니버설 앱**이라 비소모성 구매는 Apple ID 기준으로 모든 기기에 공유된다. 그래서 **상품 ID로 권한 범위를 나눈다.**
   - `pro.ios.lifetime`(iPhone·iPad 전용)은 iOS에서만, `pro.mac.lifetime`(Mac 전용)은 macOS에서만 Pro를 연다. `pro.lifetime`(전체 기기 번들)은 양쪽 모두를 연다.
   - 기존 활성 구독자 `weekly` / `monthly.10percent` / `yearly.25percent`는 양쪽 모두에서 Pro로 인정한다(기존 결제자 보호).

---

## 2. 플랫폼별 무료 / 유료 경계 매트릭스

### 2.1 macOS (`Controllers-macOS`)

> macOS 1.0은 StoreKit 없이 전체 무료로 2026-12-08 출시됨. **macOS 1.1+**부터 StoreKit 2 기반 유니버설 Pro를 연동해 오버레이 HUD를 유료화한다.

| 기능 | macOS 1.0 (라이브) | macOS 1.1+ (목표) | 비고 |
|---|---|---|---|
| 메뉴 막대 실시간 배터리 `%` & 아이콘 | Free | **Free** | 핵심 획득·상주 훅 |
| 연결 · 저전력(10/20/30/50%) · 연결 해제 우측 상단 알림 | Free | **Free** | 1.0 기제공 기능 유지 |
| 로그인 시 자동 실행 (`SMAppService`) | Free | **Free** | 1.0 기제공 기능 유지 |
| 일반 컨트롤러 테스터 창 (`MacTesterView`, DualSense/Xbox + 기본 스틱 수치) | Free | **Free** | 1.0 기제공 기능 유지 |
| **최상위 반투명 테스터 오버레이 HUD** (`MacTesterOverlayPanel`) | 미출시 | **Pro** | 게임·원격플레이·방송용 핵심 유료 기능 |
| ↳ 투명도 조절 (`0%` 완전 투명 ↔ `50%` 글래스 ↔ `100%` Charcoal) | 미출시 | **Pro** | 오버레이 핵심 가치 |
| ↳ 클릭 투과 (`ignoresMouseEvents`) & 호버 미니 컨트롤 바 | 미출시 | **Pro** | 게임 중 클릭 방해 제거 |
| ↳ 크기 프리셋 (`S/M/L`) · 위치/설정 영속화 · 전체 화면 위 상시 표시 | 미출시 | **Pro** | 방송/OBS·멀티스페이스 대응 |
| 정밀 스틱 드리프트 진단(원형도 % · 데드존 · 리포트 내보내기) | 예정 | **Pro** | Phase 2 확장 후보 |
| 광고 | 없음 | **없음** | macOS 타깃은 광고 SDK 미도입 유지 |

### 2.2 iOS / iPadOS (`Controllers`)

| 기능 | iOS 1.4.1 (현재) | iOS 1.5+ (목표) | 비고 |
|---|---|---|---|
| 실시간 컨트롤러 배터리 · 충전 상태 확인 | Free | **Free** | DualSense 공식, Xbox 확장 예정 |
| 홈 화면 / 잠금 화면 위젯 (`ControllersWidgetExtension`) | Free | **Free** | 습관·리텐션 담당 |
| 버튼 · 스틱 · 트리거 · 터치패드 실시간 테스터 (`TesterView`) | Free | **Free** | 검색 유입 핵심 기능 |
| 기본 점검 체크리스트 & 공유 카드 이미지("Checked with Ah Charge!") | 예정 | **Free** | 중고거래·커뮤니티 바이럴 |
| 백그라운드 저전력 알림 (`BGAppRefreshTask`, 기준값 10/20/30/50%) | **Pro** (또는 3시간 광고권) | **Pro** (`pro.ios.lifetime` 또는 `pro.lifetime`) | `PremiumAccess.isActive` 게이트 (`AppDelegate`) |
| Live Activity / Dynamic Island (`LiveActivityManager`) | **Pro** (또는 3시간 광고권) | **Pro** | `PremiumAccess.isActive` 게이트 |
| 보상형 광고 Pro 이용권 (`pro_pass_rewarded`) | Free 선택 옵션 (3시간, 무제한) | **1시간 × 기기당 5회** (1.5.1, 2026-12-11 확정) | 횟수는 키체인(`PassCountStore`)에 저장해 재설치해도 유지. 1.5.1 이전 사용분은 세지 않음. 다 쓰면 광고 진입점을 숨기고 구매 화면으로 보냄. 값은 앱에 고정(필요하면 `PaywallConfig.json`으로 이전) |
| 정밀 점검(스틱 오차·원형도·데드존·트리거 곡선·DualSense 진동/라이트바) | 예정 | **Pro** | Phase 2 확장 후보 |
| 상세 리포트 내보내기(이미지/PDF) & 측정 기록 보관 | 예정 | **Pro** | Phase 2 확장 후보 |

### 2.3 Android (`../AchaCharge-android`)

| 기능 | Android 1.2.0 (현재) | 향후 목표 | 비고 |
|---|---|---|---|
| 실시간 배터리 확인 · 입력 테스터 | Free | **Free** | 광고 SDK 없음 |
| 백그라운드 저전력 모니터링 알림 (`BatteryMonitor`) | **구독(주/월/연)** | **`pro_lifetime` 평생 구매 전환** | iOS/macOS 결제율 검증 후 반영 |

---

## 3. macOS 오버레이 HUD 유료화 방식 선택

오버레이를 Pro로 잠글 때 아래 두 가지 방식 중 선택한다. **macOS 1.1은 안 A로 구현한다**(2026-12-08).

| 구분 | 안 A: 오버레이 전체 Pro 잠금 + Paywall 미리보기 (권장) | 안 B: 불투명 기본 오버레이 Free / 투명도·클릭 투과 Pro |
|---|---|---|
| **무료 사용자 경험** | 메뉴 막대 `테스터 오버레이` 토글 시 Pro 안내 시트 표시 (투명/글래스/클릭투과 시각 미리보기 + `평생 Pro 해제`) | 오버레이 켜기는 가능(불투명 100%, 크기 M 고정). 투명도 슬라이더·클릭 투과·S/L 크기 조작 시 Pro 시트 표시 |
| **장점** | 가치 경계가 한 문장으로 명확("게임 위 반투명 오버레이 = Pro"). 구현 단순, 스토어 설명·스크린샷 메시지 선명 | 오버레이를 직접 띄워 보고 "투명하게 만들고 싶다 / 클릭 투과하고 싶다"는 순간에 맥락형 결제 유도 가능 |
| **단점** | 실제 내 화면 위에 띄워 보는 체험 없이 결제 결정해야 함 | 불투명 100%만으로도 만족하는 유저가 일부 이탈할 수 있음 |
| **추천 적용** | **macOS 1.1 1차 출시 기본안** (필요 시 Paywall 안에 "3분 미리보기 체험" 버튼 선택 추가) | 전환율이 낮을 때 1.2 실험안으로 전환 |

---

## 4. 상품 구성과 가격 (3-SKU 번들 앵커링)

### 4.1 확정 구조 (2026-12-08)

| 상품 ID | 이름 | 여는 범위 | 미국 | 한국 | 판매 화면 | ASC 상태 |
|---|---|---|---:|---:|---|---|
| `pro.ios.lifetime` | iPhone · iPad Pro (평생) | iOS · iPadOS | $4.99 | ₩5,500 | iOS 페이월 | 등록됨(Apple ID `6844487153`), 제출 준비 중: iOS 1.5.0과 함께 심사 |
| `pro.mac.lifetime` | Mac용 Pro (평생) | macOS | $4.99 | ₩5,500 | macOS 페이월 | 등록됨(Apple ID `6844487337`), 제출 준비 중: macOS 1.1과 함께 심사 |
| `pro.lifetime` | 전체 기기 Pro (iPhone · iPad · Mac, 평생) | iOS · iPadOS · macOS | **$6.99** | **₩8,800** | iOS·macOS 페이월(추천 배지) | 승인됨, 현재 $4.99 / ₩5,500 |

- 개별 합계 $9.98 대비 번들 $6.99(약 30% 할인)로 보이게 해, 가격 인상이 아니라 번들 혜택으로 읽히게 한다.
- 각 페이월은 **2개 카드**만 보여 준다: iOS는 `pro.ios.lifetime` + `pro.lifetime`, macOS는 `pro.mac.lifetime` + `pro.lifetime`. 번들 카드에 추천 배지와 "개별 구매 시 합계" 대비 할인 문구를 둔다. 할인율·합계는 두 상품의 `Product.price`로 계산하고 하드코딩하지 않는다.
- 비소모성 상품은 차액 업그레이드가 없다. 페이월에 "다른 기기에서도 쓰려면 처음부터 전체 기기 Pro가 유리" 한 줄을 넣는다.
- 번들가가 전용가 이하이면(번들 가격 인상 전) 앱은 할인 문구만 숨기고 카드 2개는 그대로 보여 준다. 같은 가격에 "50% 할인"이 뜨는 것을 막으면서, 심사자가 전용 상품을 앱에서 찾을 수 있어야 하기 때문이다.
- 기존 `pro.lifetime` 구매자($4.99에 산 사람)는 그대로 전체 기기 권한을 받는다. 업데이트 노트에 "얼리 구매자 혜택"으로 안내할 수 있다.
- 기기 전용 상품을 이미 가진 사용자에게는 같은 기기의 페이월을 띄우지 않는다. 다른 플랫폼 전용 상품만 가진 사용자에게는 해당 플랫폼 페이월에서 전용·번들 카드를 그대로 보여 준다.

### 4.2 국가별 가격 (ASC 수동 조정 대상)

| 상품 | 미국 | 한국 | 일본 | 유럽 (`de`/`fr`) | 영국 |
|---|---:|---:|---:|---:|---:|
| `pro.ios.lifetime` / `pro.mac.lifetime` | $4.99 | ₩5,500 | ¥800 | €4.99 | £4.49 |
| `pro.lifetime` (번들) | $6.99 | ₩8,800 | ¥1,000 | €6.99 | £5.99 |

### 4.3 출시 순서와 유의사항

1. **ASC 상품 등록**: `pro.ios.lifetime`, `pro.mac.lifetime`을 비소모성으로 만들고 9개 언어 이름·설명, 심사용 스크린샷을 넣는다. 첫 비소모성 상품은 앱 버전과 함께 심사에 제출해야 한다.
2. **앱 출시**: iOS 1.5와 macOS 1.1에 위 상품을 묶어 제출한다. 앱은 상품이 아직 없으면(StoreKit이 빈 목록을 주면) 있는 카드만 보여 주도록 만든다.
3. **번들 가격 인상 타이밍**: `pro.lifetime`을 $6.99로 올리는 시점은 iOS 1.5와 macOS 1.1이 **둘 다 판매를 시작한 뒤**다. 전용 상품 없이 번들 가격만 먼저 오르면 iOS 사용자에게는 단순 인상이 된다.
4. **가격 하드코딩 금지**: 모든 페이월은 `Product.displayPrice`만 쓴다. ASC 가격 변경이 앱 업데이트 없이 반영된다.
5. **2차 인상(선택)**: 정밀 드리프트 진단·리포트가 붙으면 번들 $9.99 / 전용 $6.99로 다시 검토한다.

### 4.4 앱 업데이트 없이 바꿀 수 있는 것 (데이터 기반 페이월, 2026-12-08)

| 바꾸려는 것 | 방법 | 앱 업데이트 |
|---|---|---|
| 가격 | ASC 가격 변경 (`Product.displayPrice`) | 필요 없음 |
| 카드 순서·배지·처음 선택 카드·카드 문구·하단 안내·할인 비교 기준 | 원격 설정 `https://dy-solution.kr/config/achacharge/paywall.json` 수정 | 필요 없음 (다음 실행 후 여는 결제 화면부터) |
| 새 상품 추가 | ASC에 규칙에 맞는 ID로 만들고 원격 설정에 카드 추가 | 필요 없음 (단, 새 IAP 첫 심사는 앱 버전과 함께 제출) |
| 새 권한 범위·새 기능 잠금 | 코드 | 필요 |

- **상품 ID 규칙**: `pro.all.*`는 모든 기기, `pro.ios.*`는 iPhone·iPad, `pro.mac.*`는 Mac을 연다. 규칙 이전 상품 `pro.lifetime`과 기존 구독 3종은 예외로 모든 기기를 연다(`ProductScope`, `Controllers/Controllers/Sources/Models/PaywallConfig.swift`).
- **설정 형식**: 앱 기본값 `Controllers/Controllers/Supporting Files/PaywallConfig.json`과 같다. 카드 문구는 `key`(앱 `Localizable.strings` 키) 또는 `text`(언어 코드별 문구, 없으면 `en`)로 쓴다. macOS는 `ko`/`en`만 쓴다.
- **안전장치**: `schema`가 1이 아니거나, 카드가 비었거나, 그 플랫폼 권한을 열지 않는 상품(예: iOS 카드에 `pro.mac.*`)이 있으면 원격 설정 전체를 버리고 이전 값(캐시 또는 앱 기본값)을 쓴다. StoreKit에 없는 상품 카드는 숨긴다.
- **원격 설정은 앱 기본값과 같게 시작한다.** 원격 파일을 바꿀 때는 DEBUG 실행 인자 `-ACPaywallConfigURL <url>`로 먼저 확인한다(스크린샷 모드 `-ACScreenshot YES`는 원격 설정을 쓰지 않는다).
- 원격 파일 위치: `dysolution-web` 저장소 `config/achacharge/paywall.json` (Vercel 배포).

## 5. macOS Pro 도입 기술 · 심사 체크리스트

macOS 1.1에서 오버레이를 Pro 기능으로 묶기 위해 필요한 작업 목록:

- [x] **macOS StoreKit 2 매니저 추가** (`MacStoreManager.swift`):
  - `SwiftyStoreKit`(SK1)을 macOS에 끌어오지 않고, macOS 14.1+ 네이티브 **StoreKit 2** (`Product.products(for:)`, `product.purchase()`, `Transaction.currentEntitlements`, `Transaction.updates`, `AppStore.sync()`)로 구현
  - 상품 ID는 하드코딩 금지 — iOS와 동일한 `ProductIDs.plist` (`lifetime`=`pro.lifetime`, `iosLifetime`=`pro.ios.lifetime`, `macLifetime`=`pro.mac.lifetime`, `subscriptions`) 참조
  - 권한 판정: `pro.lifetime` · `pro.mac.lifetime` · 활성 레거시 구독 중 하나라도 있으면 `isProActive = true` (`pro.ios.lifetime`은 macOS Pro를 열지 않음)
- [x] **macOS Pro Paywall 시트 (`MacPaywallView.swift`)**:
  - 오버레이 HUD(투명·글래스·클릭 투과) 혜택 안내
  - 2개 카드: `Mac용 Pro`(`pro.mac.lifetime`) / `전체 기기 Pro`(`pro.lifetime`, 추천 배지·개별 합계 대비 할인) — 가격은 `product.displayPrice`
  - **구매 복원(`Restore Purchases`)** 버튼 필수 (App Review 3.1.1)
  - 이용약관(`https://dy-solution.kr/terms.html`) 및 개인정보처리방침(`https://dy-solution.kr/privacy.html#acha-charge`) 링크 필수
- [x] **메뉴 막대 팝오버 연동 (`MenuBarContentView.swift`)**:
  - `!store.isProActive`일 때 `테스터 오버레이`에 `PRO` 배지 표시, 토글 클릭 시 `MacPaywallView` 오픈
  - 하단 또는 Pro 섹션에 `Pro 업그레이드` / `구매 복원` 진입점 제공
  - `store.isProActive == true`면 기존과 동일하게 즉시 오버레이 ON/OFF 및 투명도·크기·클릭 투과 제어
- [x] **오버레이 복원 가드 (`MacOverlayManager.restoreIfNeeded()`)**:
  - 앱 실행 시 StoreKit 2 권한 확인 후 `isProActive == true`일 때만 이전 오버레이 상태를 자동 복원
- [ ] **심사 전 검증**:
  - Xcode StoreKit Configuration(`.storekit`) + Apple Sandbox 계정으로 구매/복원/재실행 유지 검증
  - `python3 scripts/release_preflight_macos.py --local` 및 `python3 scripts/release_preflight.py --local` 통과

---

*기준 브랜치: `Feature/macos-tester-overlay` · 최종 갱신: 2026-12-08*
