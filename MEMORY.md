# MEMORY.md

> AchaCharge(iOS · Android) 프로젝트의 에이전트 공용 운영 메모리. 특정 에이전트(Aside, Claude, Codex, Gemini 등)의 비공개 메모리에 갇혀 있던 출시·스토어·수익화·지표 맥락을 저장소 안에서 공유합니다. 비밀번호·키스토어 암호·토큰·개인 전화번호 등 민감 정보는 절대 기록하지 마세요.

## 1. 앱·계정 식별자

| 구분 | 항목 | 값 |
|---|---|---|
| GitHub | 저장소 | `DY-Factory/AchaCharge` (구 `kangddong/AchaCharge`에서 이전) |
| iOS | App Store Connect Provider | Dongyeong Kang |
| iOS | App ID / Bundle ID / SKU | `6450749898` / `com.arex.achaCharge` / `com.arex.achaCharge` |
| iOS | App Group | `group.arex.achaCharge` |
| iOS | 구독 그룹 | `아차 충전 ! 프리미엄 - 스탠다드` (`21395338`) |
| iOS | Xcode Cloud Product | `Controllers` (`8C954070-BC2C-40CF-8194-8B7BC30CBA86`), 워크플로 `pre-release` (`release`, `release/*`) |
| iOS | AdMob 앱 ID | `ca-app-pub-7469152743628808~7969925639` |
| iOS | AdMob 광고 단위 | 보상형 `pro_pass_rewarded` (`.../7469653173`), 앱 오프닝 `app_open_foreground` (`.../3611967519`) |
| Android | Google Play 패키지 / App ID | `com.arex.achacharge` / `4974190499696402006` (계정: DY Solution) |
| Android | 저장소 위치 | `../AchaCharge-android` (독립 Kotlin 앱, 광고 SDK 없음) |
| 공통 | 기존 구독 SKU | `weekly`, `monthly.10percent`, `yearly.25percent` |
| 공통 | 정책/약관 URL | `https://dy-solution.kr/terms.html`, `https://dy-solution.kr/privacy.html#acha-charge` (Android 별도 개인정보 문서 보유) |

## 2. 라이브 출시 현황

| 플랫폼 | 라이브 버전 | 출시일 | 비고 |
|---|---|---|---|
| **iOS** | **1.4.1 (25)** (`READY_FOR_SALE`) | 2026-12-08 04:07 KST | PR #26(`release`→`main`), 태그 `ios-1.4.1`. 9개 언어 iPad 13" 스크린샷 45장(`APP_IPAD_PRO_3GEN_129`)·`ko` 구형 `APP_IPAD_PRO_129` 제거·`scripts/release_preflight.py` 린트 |
| **Android** | **1.2.0 (7)** | 2026-10-27 18:36 KST | 178개국 100% 롤아웃, 9개 언어, Play Billing 9.1.0, Play In-App Review 2.0.2, 광고 없음 |
| **macOS** | **1.0 (1)** (`READY_FOR_SALE`) | 2026-12-08 09:01 KST | 유니버설 앱(`com.arex.achaCharge`, `6450749898`), 전체 무료(StoreKit 없음). 메뉴 막대 실시간 배터리 %(`LSUIElement`), 연결·저전력 알림, DualSense·Xbox 테스터 창 + 스틱 드리프트 수치, 로그인 시 자동 실행. PR #27(→`develop`), 태그 `macos-1.0.0` |

### 주요 출시 히스토리
- **iOS 1.0.13** (2024-05-21): 초기 UIKit 앱 (iOS 14+).
- **iOS 1.1.0 (20)** (2026-10-05): SwiftUI 전환, 컨트롤러 테스터, 알림 기준값(10/20/30/50%), Live Activity, StoreKit 2 판정, 최소 iOS 15+.
- **iOS 1.1.1 (21)** (2026-10-15): AdMob(보상형 3시간 Pro 이용권, 앱 오프닝 광고), 컨트롤러 연결 시 Pro 팝업, dy-solution.kr URL 적용. (10-14 가이드라인 2.3.6 광고 연령 등급 보완 후 통과)
- **Android 1.1.0 (6)** (2026-10-17): Google Play 최초 정식 출시 (178개국).
- **iOS / Android 1.2.0** (2026-10-27~28): 6개 언어 추가(총 9개 언어), 위젯 공유 상태·잠금화면 위젯 개선, 누적 연결 3회 평가 요청 추가.
- **iOS 1.3.0 (23)** (2026-12-06 KST, 태그 `1.3.0`, PR #24): Charcoal/Mint UI, Xbox 테스터·L3/R3·터치패드, `GameControllerManager` 배터리 실시간 갱신·BGTask 재예약, 앱 오프닝 광고/시작 동의 제거, 일회성 `pro.lifetime`($4.99 / ¥800 / £4.49 / €4.99 / ₩5,500, Apple ID `6843328736`) 승인·출시, 리뷰 전환율 개선, 9개 언어 6.9" 스크린샷 45장 및 메타데이터 반영.
- **iOS 1.4.0 (24)** (2026-12-07 KST, 태그 `1.4.0`, PR #25, `READY_FOR_SALE`): 페이월 잠금 화면·Dynamic Island 시각 미리보기 카드 추가(영문 잘림 포함 수정), 컨트롤러·설정 화면에 3시간 무료 Pro 보상형 광고 직접 진입 버튼 추가, `LiveActivityManager` 실시간 상태 관찰 + 컨트롤러·설정 화면 실시간 현황 ON/OFF 및 시작/끄기 버튼 추가, 설정→컨트롤러 충전 알림 기준 즉시 동기화 수정(`UserDefaults.shared` 싱글톤 + `@AppStorage`), 9개 언어 6.9" 스크린샷 54장(6장 × 9개 언어) 업로드 및 출시 완료.
- **iOS 1.4.1 (25)** (2026-12-08 KST 판매 시작, 태그 `ios-1.4.1`, PR #26): 9개 언어 iPad 13" 스크린샷 45장(`APP_IPAD_PRO_3GEN_129`, `2048×2732` × 5장 × 9개 언어) 신규 업로드, `ko` 구형 `APP_IPAD_PRO_129` 2장 삭제, `scripts/release_preflight.py` 및 CI 프리플라이트 린트 도입 후 0 errors 통과 확인·출시 완료.
- **macOS 1.0 (1)** (2026-12-08 KST 판매 시작, 태그 `macos-1.0.0`, PR #27): 메뉴 막대 상주 앱(`LSUIElement = YES`), 연결·저전력 우측 상단 알림, DualSense·Xbox 테스터 창(스틱 드리프트 실시간 수치), 로그인 자동 실행, 10종 macOS AppIcon·`PrivacyInfo.xcprivacy`·App Sandbox(Bluetooth/USB), `ko`·`en-US` `2880×1800` 미리보기 10장 업로드 및 `scripts/release_preflight_macos.py --require-build` 0 errors 통과 후 최초 출시 완료.
- **Android 진행 중 브랜치 (`../AchaCharge-android` `feature/charcoal-mint-ui`)**: Charcoal/Mint UI 개편 + 리뷰 개선 구현 반영(미커밋·미출시).

## 3. 수익화 설정 현황

- **다음 BM (2026-12-08 확정, 정본 [docs/free-pro-boundary.md](docs/free-pro-boundary.md))**: 3-SKU — `pro.ios.lifetime` $4.99(iOS 전용) · `pro.mac.lifetime` $4.99(Mac 전용, macOS 오버레이 HUD) · 번들 `pro.lifetime` $6.99(전체 기기). 두 전용 상품은 ASC 미등록. 번들 가격 인상은 iOS 1.5·macOS 1.1이 모두 판매된 뒤. 구현 브랜치 `Feature/macos-tester-overlay` 계열.

- **iOS 1.3.0 (라이브)**에서 비소모성 `pro.lifetime` (Apple ID `6843328736`, `APPROVED`, 175개국) 단일 상품을 판매한다. 기준가 미국 $4.99 (수동 조정: 일본 ¥800, 영국 £4.49, 독일·프랑스 €4.99, 한국 ₩5,500; 9개 언어 상품명·설명).
- 기존 주간(`weekly`), 월간(`monthly.10percent`), 연간(`yearly.25percent`) 구독은 ASC에서 `APPROVED` 상태로 유지되며, 검증된 활성 권한이 있으면 계속 Pro로 인정한다(기존 포르투갈 월간 구독자 보호).
- iOS 1.3.0에서 앱 오프닝 광고(`app_open_foreground`)와 첫 실행 UMP/ATT를 제거했다. 사용자가 보상형 광고를 선택한 경우에만 온디맨드로 동의와 ATT를 요청하며, 시청 완료 시 **3시간** Pro 이용권을 제공한다.
- **Android (라이브 1.2.0)**는 기존 주·월·연 구독 상품을 제공하며 광고는 없다.

## 4. 지표 스냅샷 히스토리

### 2026-10-07 기준선 (iOS 1.1.0 직후, 최근 90일: 2026-07-08 ~ 2026-10-05)
출처: [../AchaCharge-store/aso-asis.md](../AchaCharge-store/aso-asis.md)
- 노출 3,294 (-10.3%) · 제품 페이지 조회 139 (-25.7%) · 전환율 0.66% (-44.5%)
- 최초 다운로드 17 (-39.3%) · 총 다운로드 17 (-45.2%) · 세션 35 (-67.0%)
- 앱 내 구입 3건 · 수익금 US$6 (누적 2026-10-17 기준 매출 $14.86 / 정산 $8.56 — 월간 4건, 주간 1건)
- 유입 소스: App Store 검색 14건(노출 3,051, 0.46%), 탐색 3건(노출 243, 1.23%)
- AdMob(2026-10-23 기준): 10-18 첫 트래픽 발생, 누적 $0.01

### 2026-11-10 국가별 콘솔 수요 분석 요약
출처: [reports/아차 충전 국가별 콘솔 수요.md](reports/아차%20충전%20국가별%20콘솔%20수요.md)
- 핵심 타깃(iOS × DualSense) 집중 5개국: **미국 · 일본 · 영국 · 독일 · 프랑스** (모두 현지화 완료).
- 문제: 일본·영국·미국은 수요 대비 노출/다운로드가 크게 낮고, 우크라이나·베트남·인도 등 소규모/저수요 시장 비중이 과다.
- 핵심 지렛대: ① `ja`·`en-US`/`en-GB`·`de` ASO 검색 노출 개선 ② **Xbox 컨트롤러 배터리 정식 지원**.

### 2026-12-05 최신 90일 지표 (ASC `2026-09-05~12-03` · Play `09-06~12-04` · AdMob `10-18~12-04`)
출처: [reports/90d-metrics-2026-12-05.md](reports/90d-metrics-2026-12-05.md)
- **App Store Connect (iOS)**: 노출 **14,671 (+385%)** · 페이지 조회 **525 (+307%)** · 전환율 **1.47% (+130%)** · 최초 다운로드 **161 (+973%, 11월 단일 130건; 누적 1,274건)** · 최근 30일 활성 기기 **37** · 세션 **228 (+315%)** · 크래시 **0** · 옵트인 설치/삭제 **47 / 35 (삭제율 74.5%)**.
  - 유입 소스: Search 120건(1.10%), **App Referrer 31건(72.7%)**, Browse 6건(3.70%). 상위 국가: US(21), FR(20), BR(12), TR(12), RU(8), DE(8, 4.17%); **JP·GB는 상위 15위 밖**.
  - 구독·매출: 90일 **신규 구독 0건**(기존 포르투갈 월간 1명 갱신 2건, 판매 $6.74 / 정산 **$4.06**). 전체 누적 매출 **$18.19 / 정산 $10.56**(전부 포르투갈 1명, 현재 활성 유료 구독자 **1명 / MRR $2**).
  - 평점·리뷰: 전체 국가 누적 **7건 / 평균 3.57★**(5★ 3 · 4★ 2 · 1★ 2[RU·CA]), **서면 리뷰 0건**.
- **Google Play Console (Android)**: 90일 기기 노출 **510** · 스토어 방문 **21**(전환율 38~50%) · 기기 획득 **10**(11-14 첫 획득; JP 2, US 2 등) · MAU **6** · 현재 설치 **7** · 구독 **0건 / ₩0** · 평점 **0건**.
- **Google AdMob (iOS, 2026-10-18~12-04, 48일)**: 예상 수입 **US$1.22** · 요청 **531**(52개국; 최근 7일 120요청/$0.33) · 노출 **128**(표시율 25.25%) · eCPM **$9.55**.
  - `app_open_foreground`: 519요청 / 116노출 / **$0.96** (eCPM $8.24)
  - `pro_pass_rewarded`: **12요청 / 12노출 / $0.27** (eCPM $22.23) — 519세션 대비 보상형 시청률 2.3%로 현 Pro 가치 부족 입증.
  - 국가별 수익 비중: US($0.48) + JP($0.23) = 전체의 58%; 요청량 상위: FR(90), IN(49), DE(42), BR(40), US(38), SA(29), KR(22).

## 5. 알려진 운영·제품 이슈

1. **평점 극저조 + 평균 3.57★ 하락**: 2026-12-05 ASC 전체 국가 기준 누적 1,274 다운로드 중 평점 **7건(0.55%)**, 평균 **3.57★**(5★ 3 · 4★ 2 · 1★ 2[러시아·캐나다]), 서면 리뷰 **0건**. Android 평점 0건.
2. **기존 평가 요청 로직 한계**: 누적 연결 3회 시점 1회(버전당)만 자동 요청, 설정 화면에 수동 평가 버튼 없음, 컨트롤러 연결 1~2회차에는 Pro 팝업이 선행되어 피로 유발.
   - 상태(2026-12-06): **iOS 1.3.0(23) 출시 완료**. Android는 작업 트리 반영·자동 테스트 통과 상태(출시 대기).
3. **수익화 구조 붕괴 + 삭제율 과다**: 1.2.0 기준 최근 90일 iOS 최초 다운로드 **161건(+973%, 11월 130건)**에도 **신규 유료 구독 0명**, 누적 유료 결제자는 포르투갈 **1명**(MRR $2)뿐이며 옵트인 삭제율이 **74.5%(47설치/35삭제)**. **iOS 1.3.0에 평생 구매(`pro.lifetime`)·복원·완료 안내·앱 오프닝 광고 제거를 반영해 출시 완료** — 출시 후 30·90일 효과 측정 대상(`bm-strategy-2026-12.md` §5 Go/No-Go 기준).
4. **스토어·UI 점검 해소 완료**: `ko` 구형 1.0.x iPad 스크린샷 삭제 및 9개 언어 iPad 13" 미리보기 45장 반영 완료(1.4.1), 영어 결제 화면 문구 잘림 해결 완료(1.4.0), 향후 누락 방지를 위해 `scripts/release_preflight.py` 린트 게이트 구축 완료.
5. **11월 급등 원인 및 1.3.0 반영 결과 (2026-12-05 포렌식, [reports/november-spike-and-churn-analysis.md](reports/november-spike-and-churn-analysis.md))**:
   - 11월 급등(일 노출 8.6배·다운로드 28배): **10-27 1.2.0의 8개 신규 언어 리스팅 추가(검색 증가분 92.5%)** + **ChatGPT(`com.openai.chat`) 직접 추천 29건(10-29 시작, 전환율 70.5~72.7%)**.
   - **해외 8개 언어 스크린샷 0장 문제 해소**: iOS 1.3.0에서 9개 언어 × 5장 6.9" 스크린샷(총 45장) 업로드 및 출시 완료.
   - **P0 버그 수정 출시**: 배터리 실시간 재조회·BGTask 재예약·충전/미지원 저전력 오알림 가드를 iOS 1.3.0에 반영 완료.

---

*최종 갱신: 2026-12-08*
