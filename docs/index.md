# docs/

> AchaCharge 프로젝트의 문서 카탈로그. 루트의 에이전트 공용 핵심 문서(`AGENTS.md`, `MEMORY.md`, `ARCHITECTURE.md`, `DESIGN.md`)와 본 디렉토리·리포트에 누적되는 보조 문서들의 인덱스 역할을 합니다.

## 어디에 무엇이 있나

### 루트 문서 (핵심)

| 파일 | 역할 | 주 독자 |
|---|---|---|
| [../AGENTS.md](../AGENTS.md) | 에이전트 공용 지침 — 빌드/테스트 명령, 코드 컨벤션, 브랜치 정책 | 모든 AI 에이전트 · 개발자 |
| [../MEMORY.md](../MEMORY.md) | 현재 운영 상태 — 라이브 버전, 남은 일, 식별자, 수익화, 지금 유효한 문제 | 모든 AI 에이전트 · 운영자 |
| [../CLAUDE.md](../CLAUDE.md) / [../GEMINI.md](../GEMINI.md) | 도구 호환용 얇은 포인터 (`AGENTS.md` · `MEMORY.md` 참조) | Claude Code · Gemini/Antigravity |
| [../ARCHITECTURE.md](../ARCHITECTURE.md) | 아키텍처 결정 기록(ADR-lite), 트레이드오프 | 개발자 · 리뷰어 |
| [../DESIGN.md](../DESIGN.md) | Charcoal/Mint 디자인 토큰·화면 구성·검증 | 개발자 · 디자이너 |
| [../README.md](../README.md) | 외부용 앱 소개, 지원 기기 | 외부 방문자 |
| [../reports/](../reports/) | 시장·수요·지표·BM 분석 리포트, [출시 이력](../reports/release-history.md), [지표·이슈 기록](../reports/metrics-history.md) | 기획 · 운영 · 개발 |
| [../reports/experiment-log.md](../reports/experiment-log.md) | 실험별 관찰 결과, 판단 근거와 다음 가설 | 기획 · 운영 · 개발 |
| [Mac 1.1 첫 주 성적표](../reports/mac-1.1-first-week-2027-01-02.md) | 실험 001의 첫 주 결과, iOS Pro 판매와 평점 | 기획 · 운영 |
| [Mac 1.1 6일 기록](../reports/mac-1.1-2026-12-29.md) | 실험 001의 Mac 다운로드와 구매 기기 확인 | 기획 · 운영 |

### `docs/` 디렉토리 (보조)

| 파일 | 역할 | 주 독자 |
|---|---|---|
| [controller-illustration-prompt.txt](controller-illustration-prompt.txt) | 앱 컨트롤러 일러스트의 생성 도구·원본 프롬프트 | 개발자 · 디자이너 |
| [experiment-loop.md](experiment-loop.md) | EBM 실험 루프와 가설 주도 개발(HDD)을 적용한 진행 방법과 기록 양식 | 기획 · 운영 · 개발 |
| [promo-analytics.md](promo-analytics.md) | 002의 수집 이벤트, 동의 설정, Amplitude 합성 테스트 결과와 운영 준비 | iOS · 운영 |
| [marketing.md](marketing.md) | Medium·Instagram 채널, Flow 영상 제작, 게시 순서 | 마케팅 · 에이전트 |
| [release.md](release.md) | iOS·macOS 출시, 심사 제출, 프리플라이트, 태그 절차 | 운영 · 에이전트 |
| [sandbox-testing.md](sandbox-testing.md) | 구매·복원·환불 실기기 테스트 절차 | 개발자 · 에이전트 |
| [free-pro-boundary.md](free-pro-boundary.md) | iOS·macOS·Android 무료/유료(Pro) 기능 경계, 오버레이 유료화 방식, 3-SKU 상품·가격 정책 | 기획 · 운영 · 개발 |
| [handoff-macos-tester-overlay.md](handoff-macos-tester-overlay.md) | macOS 최상위 반투명 컨트롤러 테스터 오버레이 HUD 기능 스펙·구현 핸드오프 | 개발자 |
| [tasks/macos-1.1-first-week.md](tasks/macos-1.1-first-week.md) | 실험 001의 Mac 첫 주 다운로드·Pro 구매 확인 작업 지시 | 에이전트 |
| [tasks/macos-pro-paywall.md](tasks/macos-pro-paywall.md) | macOS 1.1 StoreKit 2 Pro 권한·페이월·오버레이 잠금 작업 지시 | 개발자 · 에이전트 |
| [tasks/ios-pro-two-tier-paywall.md](tasks/ios-pro-two-tier-paywall.md) | iOS 1.5 `pro.ios.lifetime` 권한·2-카드 페이월 작업 지시 | 개발자 · 에이전트 |
| [store-listing.md](store-listing.md) | App Store 등록 정보 현지화 초안 (로케일별 이름·부제·키워드·설명, 영어 스크린샷 문구) | 운영자 |

신규 문서를 추가할 때는 위 표에 한 줄 등록하고 파일을 본 디렉토리에 작성하세요.

---

## 문서 작성 컨벤션

### 어디에 무엇을 적나

| 변경 종류 | 갱신 대상 |
|---|---|
| 새 아키텍처 결정 (UI 프레임워크, DI, 영속화, IAP 등) | `ARCHITECTURE.md`에 "결정 #N" 형식으로 추가 |
| 새 디자인 토큰 / 컴포넌트 도입 | `DESIGN.md`의 해당 절 갱신 |
| 새 빌드 명령 / scheme / 실행 인자 | `AGENTS.md`의 "빌드와 테스트" 절 |
| 출시·심사 절차 | `docs/release.md` |
| 현재 버전 / 식별자 / 판매 상태 / 지금 유효한 문제 | `MEMORY.md` (바뀌면 옛 문장을 고친다) |
| 지난 출시 / 지난 지표·이슈 | `reports/release-history.md` / `reports/metrics-history.md` |
| 시장·지표·도메인·BM 분석 리포트 | `reports/{주제}.md` |
| 특정 주제의 상세 가이드 (시퀀스, FAQ, 트러블슈팅 등) | `docs/{주제}.md` 신규 작성 + 본 인덱스에 등록 |
| 외부 사용자 안내 (앱 다운로드, 지원 기기 등) | `README.md` |

### 언어
- **본문은 한국어**로 작성합니다 (커밋 메시지·기존 README 일관성).
- 코드 식별자, API 이름, 기술 용어는 **영어 그대로** (예: `SKPaymentQueue`, `App Group`).

### 마크다운 스타일
- 제목은 `#` ~ `###` 3단계까지만. 더 깊은 계층은 글머리표·테이블로 표현.
- 파일 경로는 항상 백틱 코드 형식 또는 마크다운 링크 형식 `[표시명](경로)` 사용.
- 결정·상태 표는 GitHub Flavored Markdown 테이블 사용.

### 메타 정보
각 문서의 맨 아래에 다음 한 줄을 둡니다:

```
*기준 브랜치: <브랜치명> · 최종 갱신: YYYY-MM-DD*
```

큰 변경이 있을 때만 갱신. 매 커밋마다 손댈 필요 없음.

### 변경 이력
별도 `CHANGELOG.md`는 두지 않습니다. **Git log를 정본**으로 사용하세요.

---

*기준 브랜치: `develop` · 최종 갱신: 2026-12-29*
