# 핸드오프: macOS 컨트롤러 테스터 반투명 오버레이 (Overlay) 기능

> 작성일: 2026-12-07
> 대상 저장소: `/Users/kangdong-yeong/Desktop/Workspace/Personal-Project/AchaCharge-Workspace/AchaCharge`
> 관련 지침: [AGENTS.md](../AGENTS.md), [MEMORY.md](../MEMORY.md)

---

## 1. 작업 목표

`Controllers-macOS` 메뉴 막대 앱에 **투명(0%)과 불투명(100%) 사이의 배경 투명도를 자유롭게 조절할 수 있는 최상위(Always-on-Top) 컨트롤러 테스터 오버레이 HUD**를 추가한다.

- **핵심 사용 시나리오**: 사용자가 Mac에서 게임·원격 플레이·화면 녹화/방송을 하는 동안, 화면 구석에 반투명(또는 완전 투명) 컨트롤러 입력 오버레이를 띄워두고 버튼·스틱·트리거·터치패드 입력을 실시간으로 확인한다.
- **기존 일반 테스터 창(`MacTesterView`)과의 구분**:
  - 일반 테스터 창: 880×500 일반 macOS 창, 좌측 디바이스/스틱 드리프트 수치 카드 포함 (정밀 점검용)
  - **오버레이(신규)**: 테두리 없는 플로팅 `NSPanel`, 투명↔반투명↔불투명 배경 조절, 전체 화면/다른 앱 위 상시 표시, 클릭 투과(Click-through) 지원 (게임·방송 HUD용)

---

## 2. 현재 브랜치 및 코드 상태

- **기준 브랜치**: `Feature/macos-menubar-prototype` (최신 커밋 `38881a5`)
  - 작업 시작 전 `git status`와 현재 브랜치를 확인하고, `Feature/macos-tester-overlay` 브랜치를 생성해 작업할 것(`Feature/` 대문자 prefix 필수).
  - 만약 `Feature/macos-menubar-prototype`이 이미 `develop`에 머지되었다면 `develop`에서 분기한다.
  - **주의**: 워크스페이스에 미커밋 상태인 `reports/` 초안 파일들(`reports/medium-draft-*.md`, `reports/assets/`)은 절대 건드리거나 커밋하지 말 것.
- **현재 출시/심사 상태**:
  - iOS `1.4.1 (25)`: `WAITING_FOR_REVIEW` (`AFTER_APPROVAL`)
  - macOS `1.0 (1)`: `WAITING_FOR_REVIEW` (`AFTER_APPROVAL`, Bundle ID `com.arex.achaCharge` 유니버설 앱)
  - 이번 오버레이 기능은 **macOS `1.1.0` (또는 차기 업데이트)** 후보 기능이므로, 아직 `MARKETING_VERSION`이나 ASC 업로드는 건드리지 않고 기능 구현·로컬 실행 검증에 집중한다.

### 바로 읽어야 할 기존 macOS 파일
| 파일 | 역할 |
|---|---|
| [AchaChargeMacApp.swift](../Controllers/Controllers-macOS/AchaChargeMacApp.swift) | `@main` SwiftUI 앱 (`MenuBarExtra` + `Window(id: "tester")`) |
| [MenuBarContentView.swift](../Controllers/Controllers-macOS/MenuBarContentView.swift) | 메뉴 막대 팝오버 UI (`컨트롤러 테스터 열기`, 알림 토글, 기준값) |
| [MacTesterView.swift](../Controllers/Controllers-macOS/MacTesterView.swift) | `MacTesterModel` + DualSense/Xbox 다이어그램 + 스틱 드리프트 수치 |
| [MacTheme.swift](../Controllers/Controllers-macOS/MacTheme.swift) | Charcoal/Mint 토큰(`AppTheme`), `TesterLayout`, `TesterPalette` |
| [MacControllerMonitor.swift](../Controllers/Controllers-macOS/MacControllerMonitor.swift) | `ControllerKit` 연결 감지, 30초 폴링, 알림 발송, 로그인 자동 실행 |
| [MacNotificationManager.swift](../Controllers/Controllers-macOS/MacNotificationManager.swift) | `UNUserNotificationCenter` 알림 및 `MacCopy.isKorean` |
| [GameControllerManager.swift](../Controllers/ControllerKit/Sources/Controller/GameControllerManager.swift) | 공용 컨트롤러 입력/배터리 엔진 (`ControllerKit`) |

- **공유 중인 iOS 순수 SwiftUI 서브뷰 5개** (`Controllers/Controllers/Sources/Tester/SubViews/`):
  `DPadView.swift`, `ThumbstickView.swift`, `TriggerButtonView.swift`, `ControllerButton.swift`, `Direction.swift` — 이미 `Controllers-macOS` 타깃에 연결되어 있어 오버레이 뷰에서도 그대로 재사용 가능.

---

## 3. 기능 요구사항 (UX & 스펙)

### 3.1 오버레이 패널 (`MacTesterOverlayPanel` / `MacOverlayWindowController`)
1. **배경 투명도 조절 (투명 ↔ 반투명 ↔ 불투명)**
   - 범위: `0.0` (완전 투명: 컨트롤러 다이어그램만 표시) ~ `1.0` (불투명 Charcoal `#151A21`)
   - 기본값: 약 `0.45` ~ `0.55` (반투명)
   - 옵션: 반투명 구간(`0.05 ~ 0.90`)에서 macOS 감성에 맞는 은은한 글래스 블러(`NSVisualEffectView` `.hudWindow` / `.popover` + opacity 조절) 또는 깔끔한 알파 배경 지원. 완전 투명(`0.0`) 시 테두리·배경·윈도우 그림자(`hasShadow = false`)까지 깨끗이 사라져 컨트롤러 입력 그래픽만 떠 있어야 함.
2. **항상 위 표시 (Always on Top)**
   - `NSPanel` 스타일: `[.borderless, .nonactivatingPanel]` (게임/다른 앱 포커스를 뺏지 않음)
   - `level = .floating` (또는 `.statusBar` — 전체 화면 게임 위 표시 테스트 필요)
   - `collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]`
   - `isOpaque = false`, `backgroundColor = .clear`
3. **클릭 투과 (Click-through / 잠금 모드)**
   - `ignoresMouseEvents = true` 토글 지원: 게임 중 오버레이 위를 마우스로 눌러도 아래 게임 창에 그대로 클릭이 전달됨.
   - **안전장치 필수**: 클릭 투과를 켜면 오버레이 자체를 마우스로 클릭할 수 없으므로, **메뉴 막대 팝오버**에서 언제든 `클릭 투과 해제` / `투명도 조절` / `오버레이 켜기·끄기`를 제어할 수 있어야 함.
4. **이동 · 크기 프리셋 · 설정 영속화**
   - 클릭 투과가 꺼져 있을 때 `isMovableByWindowBackground = true`로 오버레이 어디든 드래그해서 화면 원하는 모서리에 배치 가능.
   - 크기 프리셋 (`작게 S` / `보통 M` / `크게 L`, 예: `340×200`, `460×270`, `600×350`) 또는 자유 리사이즈.
   - 투명도, 클릭 투과 여부, 크기 프리셋, 마지막 창 위치(`NSWindow.FrameAutosaveName` 또는 `UserDefaults`)를 저장해 다음 실행 때도 유지.
5. **오버레이 전용 컴팩트 UI**
   - 일반 테스터 창의 좌측 디바이스/수치 사이드바는 생략(또는 미니 배터리/드리프트 배지 옵션 토글)하고, **DualSense / Xbox 컨트롤러 다이어그램 자체가 패널을 꽉 채우도록** 배치.
   - 클릭 투과가 꺼진 상태에서 **마우스 호버(onHover) 시에만** 상단/하단에 얇은 미니 툴바(투명도 슬라이더 · 크기 S/M/L · 클릭 투과 잠금 · 닫기)를 자연스럽게 페이드인. 마우스가 벗어나면 입력 다이어그램만 깔끔하게 표시.
6. **메뉴 막대 팝오버 연동 (`MenuBarContentView.swift`)**
   - `컨트롤러 테스터 열기` 옆/아래에 **`테스터 오버레이`** 토글 또는 버튼 + 빠른 제어(투명도 슬라이더, 클릭 투과 ON/OFF)를 배치해 메뉴 막대에서 1클릭으로 켜고 끌 수 있게 함.

---

## 4. 반드시 주의할 기술 함정

1. **`GameControllerManager.shared.inputDelegate` 단일 참조 충돌**
   - 현재 [GameControllerManager.swift](../Controllers/ControllerKit/Sources/Controller/GameControllerManager.swift#L24)의 `inputDelegate`는 단일 `weak var`다.
   - 일반 테스터 창(`MacTesterView`)과 오버레이 패널이 둘 다 각자 `MacTesterModel()`을 만들면 나중에 열린 쪽이 `inputDelegate`를 덮어써 다른 쪽 입력이 멈춘다.
   - **해결 방법 (택 1)**:
     - (권장, 단순) macOS 앱에서 `MacTesterModel.shared` 단일 상태를 `MacTesterView`와 `MacTesterOverlayView`가 공유한다.
     - (또는) `ControllerKit`의 `inputDelegate`를 `delegates`와 같은 `NSHashTable` 멀티캐스트로 확장한다. *(단, `ControllerKit`을 수정할 경우 `AGENTS.md` 규칙에 따라 iOS 빌드 + macOS 빌드 + `swift test` 3가지를 모두 검증해야 함.)*
2. **다른 앱 포그라운드 상태에서 컨트롤러 입력 수신**
   - `GCController.shouldMonitorBackgroundEvents = true`가 반드시 활성화되어 있어야 다른 앱(게임/브라우저/터미널)에 포커스가 가 있는 동안에도 오버레이가 버튼·스틱 입력을 실시간 반영한다.
   - `MacTesterModel`이 활성화될 때 `manager.setupControllerInputHandlers()`가 이미 연결된 컨트롤러에도 즉시 바인딩되는지 확인.
3. **완전 투명(`opacity == 0`) 시 그림자 잔상**
   - `NSPanel.hasShadow = true` 상태에서는 배경을 투명으로 해도 사각형 그림자 박스가 남는다. 투명도가 낮아지거나 `0`일 때 `panel.hasShadow = false` (또는 SwiftUI 내부 그림자만 사용)로 처리한다.
4. **신규 Swift 파일 Xcode 프로젝트 등록**
   - 새 파일을 만들면 반드시 `Controllers/Controllers.xcodeproj/project.pbxproj`의 `Controllers-macOS` 타깃(`PBXBuildFile`, `PBXFileReference`, `Controllers-macOS` `PBXGroup`, `B5BE541D2BF9D992009BD3EF /* Sources */`)에 등록한다.
   - `scripts/release_preflight_macos.py --local`과 `scripts/release_preflight.py --local`이 깨지지 않도록 `project.pbxproj` 수정 시 iOS 타깃 설정은 건드리지 않는다.

---

## 5. 완료 기준 & 검증 명령

```bash
# 1) macOS 빌드 검증
xcodebuild build -project Controllers/Controllers.xcodeproj -scheme Controllers-macOS \
  -destination 'platform=macOS' -configuration Debug CODE_SIGNING_ALLOWED=NO

# 2) 프리플라이트 린트 (macOS & iOS 둘 다 0 errors 확인)
python3 scripts/release_preflight_macos.py --local
python3 scripts/release_preflight.py --local

# 3) 공용 패키지 단위 테스트 (ControllerKit 수정 시 iOS 빌드도 추가 확인)
swift test --package-path Controllers/ControllerKit
```

### 로컬 실기 동작 확인 체크리스트
- [ ] 메뉴 막대 팝오버에서 오버레이 ON/OFF 토글 동작
- [ ] 투명도 슬라이더 `0%` → `50%` → `100%` 전환 시 배경이 투명↔반투명↔불투명으로 자연스럽게 변함 (`0%`에서 사각형 그림자 잔상 없음)
- [ ] 오버레이를 드래그해 화면 구석에 이동 가능하고, 앱 재실행 후에도 위치·투명도·크기 유지
- [ ] 다른 앱(예: 브라우저/터미널)을 클릭해 포그라운드로 가져와도 오버레이가 항상 위에 유지되고, 컨트롤러 버튼·스틱 입력이 실시간 반영됨
- [ ] 클릭 투과(Click-through) ON 상태에서 오버레이 아래 창을 정상 클릭 가능하며, 메뉴 막대 팝오버에서 클릭 투과 해제 가능
- [ ] 일반 테스터 창(`MacTesterView`)과 오버레이를 동시에 열어도 양쪽 모두 입력이 정상 동작
