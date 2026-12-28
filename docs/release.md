# 출시 절차 (iOS · macOS)

> 출시하거나 심사에 제출할 때 읽는다. 현재 버전과 남은 일은 [../MEMORY.md](../MEMORY.md)에 있다.
> 이 Mac에서는 `xcodebuild` 앞에 `heavy run ios --`를 붙인다.

## 플랫폼별 출시 트리거 분리 (Xcode Cloud 충돌 방지)

- **iOS 출시**: `develop` → `release` fast-forward push → Xcode Cloud `pre-release` 워크플로가 자동 아카이브·ASC 업로드.
- **macOS 출시**: `release` 브랜치를 건드리지 않고(불필요한 iOS Xcode Cloud 빌드 방지) `develop`에서 `Controllers-macOS` Release 아카이브·ASC 업로드(또는 추후 전용 `release/macos` 워크플로 사용).
  - `xcodebuild archive -scheme Controllers-macOS -configuration Release -destination 'generic/platform=macOS' DEVELOPMENT_TEAM=FL4QTRRKMD -allowProvisioningUpdates` 후 `xcodebuild -exportArchive`(ExportOptions: `method=app-store-connect`, `destination=upload`)로 업로드한다. 두 명령 모두 `-authenticationKeyPath/-authenticationKeyID/-authenticationKeyIssuerID`를 준다(zsh에서는 변수 하나에 담으면 인자가 안 쪼개지므로 bash 배열 사용).
- **출시 방식**: 버전의 `releaseType`은 `MANUAL`로 두고 심사 통과 후 직접 출시한다.
- **심사 제출 주의 (ASC)**:
  - 플랫폼당 동시에 심사 중인 제출은 **최대 2건**이다. 인앱 상품 단독 제출이 칸을 차지하면 버전 제출이 `MAX_IN_REVIEW_SUBMISSIONS_PER_PLATFORM_LIMIT_REACHED`로 막힌다.
  - 이미 승인된 IAP가 있는 앱은 버전 페이지에 'IAP 연결' 섹션이 없다. 새 IAP는 각 상품 페이지의 **'심사에 추가'**로 해당 플랫폼의 버전 제출 초안에 넣어 버전과 함께 제출한다(API `inAppPurchaseSubmissions`·`reviewSubmissionItems`로는 초안에 넣을 수 없음).
  - Mac 전용 상품을 iOS 제출에 함께 넣었다면 심사 메모에 "macOS 앱에서만 판매"라고 적는다.
  - 버전 제출은 API로 가능하다: `POST /v1/reviewSubmissions`(platform) → `POST /v1/reviewSubmissionItems`(appStoreVersion) → `PATCH submitted=true`.
  - 거절 후 재제출(API): 문제를 고친 뒤 `PATCH /v1/reviewSubmissionItems/<id>` `resolved=true`(항목 `REJECTED`→`READY_FOR_REVIEW`) → 같은 제출에 `PATCH submitted=true`. 항목을 풀지 않으면 "Version is not ready to be submitted yet" 409가 난다.
  - 심사 대기 중 설명을 고치려면 제출 취소(API): `PATCH /v1/reviewSubmissions/<id>` `canceled=true` → 버전이 `DEVELOPER_REJECTED`로 풀린다. 함께 낸 IAP는 `READY_TO_SUBMIT`으로 빠진다. 새 제출 초안에 버전을 API로 넣은 뒤, IAP 상품 페이지 '심사에 추가' 메뉴에서 그 '<플랫폼> 제출 초안'을 고르면 다시 들어간다. 항목 수가 취소 전과 같은지 확인하고 `submitted=true`.
  - **앱 설명에 약관 링크 필수(모든 플랫폼·로케일)**: 앱 레코드에 승인된 자동 갱신 구독(`weekly` 등, 기존 구독자 보호용으로 유지 중)이 있어서, 결제를 붙인 버전의 설명에 이용 약관(EULA) 링크가 없으면 3.1.2 자동 거절된다(macOS 1.1, 2026-12-10). iOS 1.5.0도 2026-12-14에 9개 언어 설명에 EULA 줄을 넣어 다시 제출했다([store-listing.md](store-listing.md)). 설명 끝에 개인정보 처리방침·`https://dy-solution.kr/terms.html`·Apple 표준 EULA 링크를 둔다.

## App Store 심사 제출 전 필수 프리플라이트 린트 (iOS / macOS 분리)

- **iOS (`scripts/release_preflight.py`)**: 제출 전 `python3 scripts/release_preflight.py --local --asc <version>` **exit 0** 확인 필수.
  - `MARKETING_VERSION` 4곳 일치 및 UI 테스트 버전 어서션 일치
  - 9개 언어 `Localizable.strings` 문법(`plutil -lint`), 키 100% 일치, Swift `.localized` 리터럴 누락 0건
  - ASC 9개 로케일(`ko`, `en-US`, `ja`, `es-MX`, `pt-BR`, `ru`, `tr`, `fr-FR`, `de-DE`) 모두 `whatsNew` 작성 완료
  - ASC 9개 로케일 모두 **`APP_IPHONE_67`(iPhone 6.9")** AND **`APP_IPAD_PRO_3GEN_129`(iPad 13")** 스크린샷 최소 3장 이상 `COMPLETE`
  - 구형 레거시 세트(`APP_IPAD_PRO_129`)에 옛날 스크린샷 잔류 0건
  - 연결된 빌드의 `VALID` 상태 및 수출 규정(`usesNonExemptEncryption`) 설정 완료
- **macOS (`scripts/release_preflight_macos.py`)**: 제출 전 `python3 scripts/release_preflight_macos.py --local --asc <version> --require-build` **exit 0** 확인 필수(`LSUIElement`, Bluetooth/USB sandbox entitlements, `APP_DESKTOP` 16:10 스크린샷, 빌드 `VALID`).

## 심사 통과 후 마무리 & 플랫폼별 Git 태그

- `release` (또는 macOS 단독 배포 시 `develop`) → `main` PR 머지
- 플랫폼 접두사 annotated tag 생성·푸시: iOS는 `ios-<version>` (예: `ios-1.4.1`, 기존 `1.4.0` 호환), macOS는 `macos-<version>` (예: `macos-1.0.0`)
- 머지된 작업 브랜치를 로컬과 원격에서 삭제, `MEMORY.md` 갱신(지난 버전은 [../reports/release-history.md](../reports/release-history.md)로 옮긴다).

---

*기준 브랜치: `develop` · 최종 갱신: 2026-12-29*
