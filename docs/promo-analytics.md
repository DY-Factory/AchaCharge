# 002 준비 · iOS Pro 안내 측정

2026년 12월 24일에 [AchaCharge 전용 Amplitude 프로젝트](https://app.amplitude.com/analytics/snowy-feather-416450/settings/projects/941027/general)를 무료 플랜에 만들고 appService의 실험 002에 연결했다. 미국 리전, UTC 기준이다. 002는 관찰 전이며 운영 전송은 기본으로 꺼져 있다.

## 선택한 방식

[Amplitude HTTP V2](https://amplitude.com/docs/apis/analytics/http-v2)로 필요한 화면 행동만 보낸다. appService가 이미 사용하는 [Dashboard REST API](https://amplitude.com/docs/apis/analytics/dashboard-rest)에서 동일한 방식으로 횟수를 가져올 수 있다. 틴들과 프로젝트, 수집 키, 조회 비밀 키를 분리한다. 스토어 판매 보고서는 구매 완료와 환불의 기준으로 계속 쓴다.

002의 단위는 동의한 이용자에게 실제로 표시된 안내 한 건이다. 같은 사람이 여러 번 포함될 수 있다. 실행마다 임시 ID가 달라 사용자 수, 잔존율, 중복 사용자 수에 이 데이터를 쓰면 안 된다. 자발적 참여로 생기는 선택 편향 때문에 전체 사용자의 행동으로 일반화하기 어렵다.

## 기록과 해석

| 이벤트 | 위치 | 한 번으로 세는 조건 |
|---|---|---|
| `pro_promo_view` | `ProPromotionManager.presentAlert` | 실제 표시 완료. 빠르게 선택하면 해당 선택으로 표시를 확인한다. |
| `pro_promo_later` | 취소 버튼 | ‘나중에’ 선택 |
| `pro_promo_ad` | 광고 버튼 | 광고를 보겠다는 선택. 완료·이용권 지급은 별도다. |
| `pro_promo_explore` | Pro 버튼 | 구매 화면을 보겠다는 선택 |
| `paywall_view` | `IAPOnboardingViewController.viewDidAppear` | 구매 화면 인스턴스의 첫 표시 |
| `paywall_prices_ready` | `loadPrice`와 `viewDidAppear` | 표시된 화면에서 가격이 있는 상품이 하나 이상일 때 처음 한 번. `plans`에 카드 수 기록 |
| `paywall_product_selected` | `tappedPlanCard` | 사용자가 누른 카드. 기본 선택 제외 |
| `paywall_purchase_attempt` | `tappedStartPreminumButton` | 가격 확인 후 실제 구매 호출 직전. 가격 재조회·복원 제외 |

- 안내 선택은 표시당 최대 한 번이다. 표시가 생략된 평가 요청, 기존 Pro, 중복 연결, 스크린샷 모드는 제외한다. 선택의 UTC 집계일은 표시한 시각을 따른다.
- `schema=promo_v1`, `variant=baseline`, `build_channel=test|store`, 버전, `source=promo|settings|liveActivity|other`를 구분한다. `lockscreen_eligible=yes`는 잔량 정보가 있고 실시간 현황이 허용된 iPhone이다. 구매 화면의 상품 범위는 `plan_scope=ios|all`만 보낸다.
- 잔량, 컨트롤러 이름, 계정, 구매 영수증, 실제 가격, IDFA, IDFV는 본문에 넣지 않는다. 실행별 임시 UUID와 전송 중복을 방지하는 이벤트 UUID를 사용한다. 큐는 최대 100건이다. 실패하면 30초에서 최대 30분까지 간격을 늘려 재시도하고 72시간이 지난 이벤트는 다음 전송에서 제외한다. 동의를 철회하면 진행 중인 요청을 취소하고 대기열을 지운다. 이미 서버에 도착한 기록까지 지우는 기능은 아니다.
- 002의 기준은 표시 최소 20회에서 ‘나중에’ 선택률 50% 이상이다. UTC 14일이 지나도 부족하면 28일로 연장한다. 합계가 맞지 않거나 집계 오류가 있으면 원인을 확인한다. 003에서는 변경 문구를 별도 버전으로 태깅하고 집계 조건을 바꿔야 한다. 현재 자동 조회는 기준 문구만 포함한다.

## 12월 24일 합성 테스트 결과

한국 시각 01시 46분(12월 23일 16시 46분 UTC)에 Swift 테스트가 생성한 10건을 전송했다. 전송 시각을 맞추고 `version=qa-fixture`, `synthetic=true`, `build_channel=test`를 붙였다. Amplitude가 10건을 수신했고 조회 API에서 8종을 모두 확인했다.

| 조회 조건 | 표시 | 나중에 | 광고 보기 | Pro 알아보기 |
|---|---:|---:|---:|---:|
| 테스트 전체 | 3 | 1 | 1 | 1 |
| 테스트 중 잠금 화면 대상 | 2 | 1 | 0 | 1 |
| 운영 채널 | 0 | 0 | 0 | 0 |

설정 경유 구매 화면 표시, 가격 준비, 카드 선택, 구매 시도도 각 1건이다. 광고 시청과 결제는 실행하지 않았다. appService의 ‘오늘 테스트 집계 확인’에서 첫 행과 같은 수치를 확인하고 002 검증 메모로 저장했다. 합성 전송과 집계 경로를 검증했으며, 실제 컨트롤러 연결과 버튼 조작을 통한 기기 검증은 남아 있다.

## 준비와 검증 순서

1. `scripts/test_promo_analytics.sh`로 실제 네트워크를 차단한 검증을 실행한다. 동의 전, 중복·빠른 선택, 세 선택지, 구매 화면, 실패 후 재시도와 동의 철회를 확인한다. `PROMO_FIXTURE_PATH`를 정하면 합성 이벤트만 JSON으로 저장한다.
2. 아차 충전 전용 Amplitude 프로젝트의 시간대를 UTC로 맞춘다. 이 구현은 기본 미국 리전을 쓴다. 수집용 프로젝트 API 키만 iOS 빌드 설정에 주입한다. 프로젝트 비밀 키는 appService 수집 서버에만 둔다. 키를 저장소에 커밋하지 않는다.
3. 로컬 전용 `Controllers/Analytics.local.xcconfig`에 `ACHA_AMPLITUDE_TEST_KEY = <프로젝트 수집 키>`를 둔다. 이 파일은 Git에서 제외하고 iOS Debug 타깃에서만 선택적으로 읽는다. Xcode에서 `-ACAnalyticsTest YES`로 실행한다. 설정에서 분석을 허용하고 실행을 바꿔 가며 안내를 세 번 표시해 세 버튼을 한 번씩 선택한다. `-ACScreenshot`을 함께 쓰면 수집하지 않는다. Debug 광고는 테스트 단위만 쓴다.
4. appService의 실험 002 → 측정 검증 → 오늘 테스트 집계 확인에서 UTC 당일의 표시 3회, 선택 각 1회를 대조한다. 같은 날 여러 번 테스트했다면 누계와 테스트 전후 차이를 따로 확인한다. 테스트와 운영은 같은 프로젝트라도 `build_channel`로 분리한다.
5. [Apple의 데이터 공개 항목](https://developer.apple.com/app-store/app-privacy-details/)과 [심사 지침 5.1.1](https://developer.apple.com/app-store/review/guidelines/#privacy)에 맞춰 실제 전송 데이터, 프로젝트의 IP 처리·보존·삭제 설정, 동의 안내, 개인정보처리방침과 App Store Connect 응답을 출시 전에 대조한다. 매니페스트에는 분석 목적의 제품 상호작용을 추가했다. 외부 고지 변경이나 출시를 실행하지 않았다.
6. 운영 빌드에서 `ACHA_AMPLITUDE_API_KEY`와 `ACHA_ANALYTICS_ENABLED=YES`를 설정하고 App Store 배포 영수증이 있는 빌드에서 사용자가 설정 스위치를 켜야 운영 전송이 시작된다. 시뮬레이터 Release, TestFlight 및 Sandbox는 운영 전송 대상에서 제외한다. 수집을 확인한 뒤 측정 가능한 버전 배포 다음 UTC 날짜를 시작일로 별도 지정한다.

[실험 기록](../reports/experiment-log.md) · [실험 운영 가이드](experiment-loop.md)
