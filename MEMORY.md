# MEMORY.md

> AchaCharge(iOS · macOS · Android)의 **현재** 운영 상태. 모든 세션에서 자동으로 읽히므로 지금 유효한 값만 둔다.
> 지난 기록은 [출시 이력](reports/release-history.md)과 [지표·이슈 기록](reports/metrics-history.md)에 있다. 비밀번호·토큰·전화번호는 적지 않는다.

## 1. 라이브 버전

| 플랫폼 | 버전 (빌드) | 출시일 (KST) |
|---|---|---|
| iOS | 1.5.0 (26) | 2026-12-15 |
| macOS | 1.1 (2) | 2026-12-22 |
| Android | 1.2.0 (7) | 2026-10-27 |

iOS·macOS 상태는 2026-12-29에 ASC API로 확인했다(`READY_FOR_DISTRIBUTION`). 심사 중인 버전은 없다.

## 2. 남은 일

- iOS 1.5.0·macOS 1.1 마무리: `release` → `main` 머지, 태그 `ios-1.5.0`·`macos-1.1`.
- `pro.lifetime` 가격 인상($4.99 → $6.99, ₩5,500 → ₩8,800): 두 앱이 모두 판매 중이어서 조건은 찼다. **사용자 승인 전에는 바꾸지 않는다.**
- PR #34(광고 Pro 이용권 1시간·기기당 5회 제한)는 열려 있다. 현재 동작은 1회 3시간이다.
- 실험: 001은 2026-12-29 이후 Mac 첫 주 자료를 확인한다. 002는 관찰 전이며 실기기 검증과 개인정보 고지 점검이 남았다. 이어 갈 때 [실험 기록](reports/experiment-log.md)을 먼저 읽는다.
- Android `feature/charcoal-mint-ui`(UI 개편, 평가 요청 개선)는 미커밋·미출시다.

## 3. 식별자

| 구분 | 항목 | 값 |
|---|---|---|
| GitHub | 저장소 | `DY-Factory/AchaCharge` |
| iOS·macOS | App ID / Bundle ID / SKU | `6450749898` / `com.arex.achaCharge` / `com.arex.achaCharge` |
| iOS | 위젯 Bundle ID / App Group | `com.arex.achaCharge.widget` / `group.arex.achaCharge` |
| iOS | BG Task ID | `com.controller.battery` |
| ASC | API 키 | Key ID `8WZHQN99ST`, `~/.appstoreconnect/private_keys/AuthKey_8WZHQN99ST.p8`. JWT는 `scripts/release_preflight.py`의 `make_asc_jwt()` 재사용 |
| ASC | Provider / 구독 그룹 | Dongyeong Kang / `아차 충전 ! 프리미엄 - 스탠다드`(`21395338`) |
| iOS | Xcode Cloud | `Controllers`(`8C954070-BC2C-40CF-8194-8B7BC30CBA86`), 워크플로 `pre-release`(`release`, `release/*`) |
| iOS | AdMob 앱 / 보상형 단위 | `ca-app-pub-7469152743628808~7969925639` / `pro_pass_rewarded`(`.../7469653173`) |
| Android | 패키지 / Play App ID | `com.arex.achacharge` / `4974190499696402006`(계정 DY Solution) |
| 공통 | 약관·개인정보·지원 | `https://dy-solution.kr/terms.html`, `https://dy-solution.kr/privacy.html#acha-charge`, `https://dy-solution.kr/support.html` |

## 4. 수익화

기능 경계와 가격 정책의 정본은 [docs/free-pro-boundary.md](docs/free-pro-boundary.md)다. 아래는 2026-12-29 ASC 조회 값이다.

| 상품 | Apple ID | 여는 범위 | 상태 | 현재 가격 |
|---|---|---|---|---|
| `pro.lifetime` | `6843328736` | 전체 기기 | 승인 | $4.99 / ₩5,500 |
| `pro.ios.lifetime` | `6844487153` | iPhone·iPad | 승인 | $4.99 / ₩5,500 |
| `pro.mac.lifetime` | `6844487337` | Mac | 승인 | $4.99 / ₩5,500 |

- 세 상품 모두 일본 ¥800, 영국 £4.49, 독일·프랑스 €4.99다.
- 기존 구독 `weekly`, `monthly.10percent`, `yearly.25percent`는 iOS에서 새로 팔지 않는다. 기존 구독자를 위해 승인 상태와 Pro 권한을 유지한다.
- iOS 광고는 보상형 하나뿐이다. 끝까지 보면 3시간 Pro를 준다. macOS와 Android에는 광고가 없다.
- Android는 주·월·연 구독을 판다.

## 5. 지금 유효한 문제

- **평점**: 2026-12-05 기준 iOS 7건, 평균 3.57★, 서면 리뷰 0건. Android 0건. 평가 요청 방식은 iOS 1.3.0에서 바꿨다([ARCHITECTURE.md](ARCHITECTURE.md) 결정 #14).
- **유료 전환**: 2026-12-05 기준 활성 유료 구독자 1명(포르투갈). 평생 이용권의 30·90일 효과는 [bm-strategy §5](reports/bm-strategy-2026-12.md) 기준으로 판단한다.
- **삭제율**: 2026-12-05 기준 90일 옵트인 설치 47건, 삭제 35건.
- **Pro 구매**: 2026-12-08~21 판매 보고서에서 0건. 결제 화면 노출 수는 아직 재지 않는다.
- **유입**: 핵심 5개국은 미국·일본·영국·독일·프랑스다. 일본·영국은 수요에 비해 유입이 적다.

---

*최종 갱신: 2026-12-29*
