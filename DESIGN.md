# AchaCharge UI — Charcoal / Mint

2026-10-29 적용. 사용자 승인 시안: 배터리·연결 안내·가로 테스터·설정의 라이트/다크 화면.

## 색상과 배치

| 역할 | Light | Dark |
|---|---|---|
| 앱 배경 | `#F4F6F5` | `#151A21` |
| 카드 | `#FFFFFF` | `#202832` |
| 테두리 | `#E6EBE9` | `#303B45` |
| 민트 장식·정상 배터리 | `#59DDB5` | `#59DDB5` |
| 버튼·선택 상태의 글자 | `#087D62` | `#59DDB5` |
| 보조 글자 | `#5F6E78` | `#B0BEC4` |

민트 버튼 위에는 짙은 녹색 글자를 쓴다. 일반 본문은 시스템 semantic color를 쓰고 보조 글자는 대비를 확보한 동적 컬러를 쓴다. 배터리 링은 20% 이하 빨강, 40% 이하 주황, 나머지 민트다. 수치·문구를 함께 제공한다.

카드 모서리 24pt, 기본 바깥 여백 20pt, 카드 안 여백 20–22pt. 폼은 최대 560pt로 제한하고 긴 내용과 큰 글씨는 스크롤한다. 시안의 고정 탭 바를 따르며 시스템 구매·알림 동작은 유지한다.

## 화면

- 배터리: 기기 이름/연결 상태 → 컨트롤러 일러스트 → 숫자가 중앙에 있는 링 → 충전 상태. 아래 카드에서 기존 10/20/30/50% 알림 기준 선택. 배터리 정보 없음은 실제 0%와 구분한다.
- 미연결: 일러스트, 기존 3단계 페어링 안내, 대기 표시, 새로고침. Android에는 기존 Bluetooth 설정 이동도 유지한다.
- 테스터: 가로 화면. 실제 컨트롤러 정면 사진(Wikimedia Commons, CC BY-SA 4.0·CC BY 4.0)에서 뽑은 실루엣을 선으로 그리고(아래로 흐려지는 그립), 버튼도 사진에서 잰 실제 위치에 둔다. DualSense는 큰 사다리꼴 터치패드와 스틱 사이 PS 버튼, Xbox는 비대칭 스틱·방향키 홈이 보인다. 떨어진 네 개의 오각형 방향키, 밝은 링 하우징 안의 어두운 스틱을 그린다. 몸체가 x 50…610에 오는 660pt 폭 좌표계(`TesterLayout`)를 화면 크기에 맞는 배율로 그린다(scaleEffect를 쓰지 않아 확대해도 선명하다). Xbox 컨트롤러가 연결되면 같은 스타일로 Xbox 배치(왼쪽 스틱 위·방향키 홈과 오른쪽 스틱 아래, ABXY, View/Menu/Xbox, LB/RB·LT/RT)를 그린다. 기종은 ControllerKit `Controller.layout`이 정하고, 그 밖의 컨트롤러는 DualSense 배치로 보인다. 왼쪽 연결 카드·오른쪽 상단 배터리·가로형 하단 탭 바를 승인 시안에 맞춘다. OS 입력을 그대로 표시하고 눌림 상태만 민트로 강조한다. iOS·Android의 축 방향 차이는 기존 입력 모델을 따른다.
- 설정: 실제 구독/광고 이용권 상태가 표시되는 Pro 카드, 알림 기준, 구매 복원, 앱 정보, 기존 법적 링크. Android 전용 알림 권한·구독 관리·백그라운드 제한 안내는 유지한다.

iOS 테스터의 스틱 누르기(L3/R3)는 민트 테두리로 표시한다. DualSense·DualShock의 터치패드는 두 손가락 위치를 점으로, 클릭은 면과 테두리 강조로 보여 준다. 테스터가 보이는 동안 Create·PS 버튼의 `preferredSystemGestureState`를 `.disabled`로 요청해 시스템 제스처 판별로 인한 입력 지연을 줄이고, 화면을 나가면 `.enabled`로 복원한다. OS가 이 요청을 존중하는지와 실제 지연은 실기기에서 확인해야 한다.

## 구현 위치

- iOS: `Sources/AppTheme.swift`와 Asset Catalog의 동적 컬러. 기존 SwiftUI 화면을 수정했고 설정은 기존 UIViewController에서 SwiftUI 콘텐츠를 호스팅한다. 구매·복원 동작은 기존 StoreKitManager/IAP 화면을 호출한다.
- Android: 독립 Android 저장소의 MainActivity/TesterView, 자체 VectorDrawable 아이콘, `values`/`values-night` 테마. UI 라이브러리를 추가하지 않는다.
- 앱 신규 문자열은 기존 9개 언어에 모두 추가한다.
- 위젯과 Live Activity는 이번 화면 시안 범위에 포함되지 않아 기존 배치와 동작을 유지한다.

## 이미지 출처

컨트롤러 일러스트는 승인된 시안을 스타일 참조로 built-in imagegen으로 새로 제작했다. 실제 Sony 제품 사진이나 로고를 배포 자산으로 복사하지 않았다. PNG 알파 투명도를 보존했다. 900px 폭이며 양 플랫폼에서 같은 이미지로 표시한다.

- iOS: `Controllers/Controllers/Supporting Files/Assets.xcassets/ControllerHero.imageset/controller-hero.png`
- Android: `app/src/main/res/drawable-nodpi/controller_hero.png`
- 생성 도구: built-in `image_gen`, `transparent_background: true`
- 최종 생성 프롬프트: [controller-illustration-prompt.txt](docs/controller-illustration-prompt.txt)

## 검증

`Controllers-UI` shared scheme의 UI 테스트는 배터리 정보 없음/0%/72%, 미연결 안내, 가로 테스터 입력(L3/R3·터치패드 두 손가락과 클릭 포함), Xbox 배치, 알림 기준 저장/재실행 유지, 정보 화면 열기를 확인한다. 실행 시 `-ACScreenshot YES` fixture를 사용한다. `-ACMockInput YES`는 DEBUG 전용 입력 예시로 실제 `ControllerInput` 상태 갱신 경로를 거친다. ControllerKit 단위 테스트는 스냅샷 컨트롤러로 L3/R3 누름·해제 전달과 시스템 제스처 설정·복원 요청을 확인한다.

Android는 단위 테스트, lint, Debug/Release 빌드와 기존 계측 테스트를 실행한다. 계측 테스트에 배터리 정보 없음/실제 0% 구분을 추가했다. `--ez mockInput true`는 debug 소스셋에서만 동작한다.

실물 컨트롤러·실제 구독 결제·광고 시청은 별도 실기기 검증이 필요하다.

*기준 브랜치: `Feature/charcoal-mint-ui` · 최종 갱신: 2026-10-30*
