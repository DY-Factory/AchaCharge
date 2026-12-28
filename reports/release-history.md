# 출시 이력

> 지난 기록이다. 각 항목은 당시 기준이며 현재 버전은 [../MEMORY.md](../MEMORY.md)에 있다.

- **iOS 1.0.13** (2024-05-21): 초기 UIKit 앱 (iOS 14+).
- **iOS 1.1.0 (20)** (2026-10-05): SwiftUI 전환, 컨트롤러 테스터, 알림 기준값(10/20/30/50%), Live Activity, StoreKit 2 판정, 최소 iOS 15+.
- **iOS 1.1.1 (21)** (2026-10-15): AdMob(보상형 3시간 Pro 이용권, 앱 오프닝 광고), 컨트롤러 연결 시 Pro 팝업, dy-solution.kr URL 적용. (10-14 가이드라인 2.3.6 광고 연령 등급 보완 후 통과)
- **Android 1.1.0 (6)** (2026-10-17): Google Play 최초 정식 출시 (178개국).
- **iOS / Android 1.2.0** (2026-10-27~28): 6개 언어 추가(총 9개 언어), 위젯 공유 상태·잠금화면 위젯 개선, 누적 연결 3회 평가 요청 추가.
- **iOS 1.3.0 (23)** (2026-12-06 KST, 태그 `1.3.0`, PR #24): Charcoal/Mint UI, Xbox 테스터·L3/R3·터치패드, `GameControllerManager` 배터리 실시간 갱신·BGTask 재예약, 앱 오프닝 광고/시작 동의 제거, 일회성 `pro.lifetime`($4.99 / ¥800 / £4.49 / €4.99 / ₩5,500, Apple ID `6843328736`) 승인·출시, 리뷰 전환율 개선, 9개 언어 6.9" 스크린샷 45장 및 메타데이터 반영.
- **iOS 1.4.0 (24)** (2026-12-07 KST, 태그 `1.4.0`, PR #25, `READY_FOR_SALE`): 페이월 잠금 화면·Dynamic Island 시각 미리보기 카드 추가(영문 잘림 포함 수정), 컨트롤러·설정 화면에 3시간 무료 Pro 보상형 광고 직접 진입 버튼 추가, `LiveActivityManager` 실시간 상태 관찰 + 컨트롤러·설정 화면 실시간 현황 ON/OFF 및 시작/끄기 버튼 추가, 설정→컨트롤러 충전 알림 기준 즉시 동기화 수정(`UserDefaults.shared` 싱글톤 + `@AppStorage`), 9개 언어 6.9" 스크린샷 54장(6장 × 9개 언어) 업로드 및 출시 완료.
- **iOS 1.4.1 (25)** (2026-12-08 KST 판매 시작, 태그 `ios-1.4.1`, PR #26): 9개 언어 iPad 13" 스크린샷 45장(`APP_IPAD_PRO_3GEN_129`, `2048×2732` × 5장 × 9개 언어) 신규 업로드, `ko` 구형 `APP_IPAD_PRO_129` 2장 삭제, `scripts/release_preflight.py` 및 CI 프리플라이트 린트 도입 후 0 errors 통과 확인·출시 완료.
- **macOS 1.0 (1)** (2026-12-08 KST 판매 시작, 태그 `macos-1.0.0`, PR #27): 메뉴 막대 상주 앱(`LSUIElement = YES`), 연결·저전력 우측 상단 알림, DualSense·Xbox 테스터 창(스틱 드리프트 실시간 수치), 로그인 자동 실행, 10종 macOS AppIcon·`PrivacyInfo.xcprivacy`·App Sandbox(Bluetooth/USB), `ko`·`en-US` `2880×1800` 미리보기 10장 업로드 및 `scripts/release_preflight_macos.py --require-build` 0 errors 통과 후 최초 출시 완료.
- **iOS 1.5.0 (26)** (2026-12-15 KST 판매 시작, 태그 `ios-1.5.0`): 2-카드 페이월(`pro.ios.lifetime`·`pro.lifetime`), 구매 복원 전용 문구, IAP `pro.ios.lifetime`·`pro.mac.lifetime` 함께 제출. 12-14 9개 언어 설명에 Apple 표준 EULA 링크를 넣으려고 제출을 취소하고 IAP 2개와 함께 재제출했다.
- **macOS 1.1 (2)** (2026-12-22 KST 판매 시작, 태그 `macos-1.1`): 테스터 오버레이 HUD(Pro), Mac용 Pro·전체 기기 Pro 페이월, 지원 URL `https://dy-solution.kr/support.html`. 12-10 3.1.2 자동 거절(설명에 약관 링크 없음) → 설명 `ko`·`en-US`에 약관·EULA 링크 추가 후 재제출 → 12-14 취소 후 다시 제출했다.
- [iOS·macOS 출시 소스 반영 #38](https://github.com/DY-Factory/AchaCharge/pull/38)의 기준은 `43b5db8`이다. iOS는 Xcode Cloud 빌드 26에서 확인했다. Mac은 빌드 2 업로드 시점의 로컬 체크아웃과 macOS 타깃·공용 패키지의 변경 이력을 근거로 같은 커밋을 사용한다. Mac 아카이브 원본은 확인하지 못했다.
- iOS 1.5.0과 macOS 1.1 모두 Sandbox 실기기 테스트를 통과했다(구매·복원·재설치·iOS 전용 구매의 Mac 무료 유지·환불).
- **Android 진행 중 브랜치 (2026-12-08 기준) (`../AchaCharge-android` `feature/charcoal-mint-ui`)**: Charcoal/Mint UI 개편 + 리뷰 개선 구현 반영(미커밋·미출시).

## 그 밖의 기록

- 판매 시작 시각: iOS 1.4.1은 2026-12-08 04:07 KST, macOS 1.0은 같은 날 09:01 KST.
- Android 1.2.0 (7): 2026-10-27 18:36 KST, 178개국 100% 배포, Play Billing 9.1.0, Play In-App Review 2.0.2, 광고 없음.
- 제거된 AdMob 앱 오프닝 단위: `app_open_foreground`(`ca-app-pub-7469152743628808/3611967519`). iOS 1.3.0부터 쓰지 않는다.

---

*기준 브랜치: `develop` · 최종 갱신: 2026-12-29*
