#!/usr/bin/env python3
"""
AchaCharge iOS Release Preflight Lint

배포·심사 제출 전 흔한 누락(iPad 스크린샷 누락, 구형 레거시 스크린샷 잔류,
9개 언어 키 불일치, 버전 불일치, 빌드 미연결 등)을 기계적으로 검출합니다.

Usage:
  # 1) 로컬 코드·버전·9개 언어 로컬라이제이션 검증 (CI / PR 필수)
  python3 scripts/release_preflight.py --local

  # 2) 로컬 + App Store Connect 원격 제출 사전 검증 (심사 제출 전 필수 게이트)
  python3 scripts/release_preflight.py --local --asc 1.4.1
"""

import argparse
import base64
import json
import os
import pathlib
import re
import struct
import subprocess
import sys
import time
import urllib.error
import urllib.request

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
APP_LOCALES = ["ko", "en", "ja", "es", "pt-BR", "ru", "tr", "fr", "de"]
ASC_LOCALES = ["ko", "en-US", "ja", "es-MX", "pt-BR", "ru", "tr", "fr-FR", "de-DE"]

# App Store Connect 설정 (키는 ~/.appstoreconnect/private_keys/ 에서만 읽고 절대 출력하지 않음)
ASC_APP_ID = "6450749898"
ASC_ISSUER_ID = "cd060432-ecc7-4617-9a1c-556b19233ca7"
ASC_KEY_ID = "8WZHQN99ST"
ASC_KEY_PATH = os.path.expanduser(f"~/.appstoreconnect/private_keys/AuthKey_{ASC_KEY_ID}.p8")

REQUIRED_ASC_DISPLAY_TYPES = {
    "APP_IPHONE_67": 3,          # iPhone 6.9"/6.7" 최소 3장
    "APP_IPAD_PRO_3GEN_129": 3,  # iPad 13"/12.9" (3세대+) 최소 3장
}
FORBIDDEN_LEGACY_DISPLAY_TYPES = {
    "APP_IPAD_PRO_129",          # 구형 12.9" 2세대 전용 세트 — 비워두면 3GEN을 자동 상속
}


class CheckRunner:
    def __init__(self):
        self.errors = []
        self.warnings = []

    def ok(self, msg: str):
        print(f"  [PASS] {msg}")

    def warn(self, msg: str):
        self.warnings.append(msg)
        print(f"  [WARN] {msg}")

    def fail(self, msg: str):
        self.errors.append(msg)
        print(f"  [FAIL] {msg}")


def check_local(runner: CheckRunner):
    print("\n== 1. Local Code / Version / Localization Checks ==")

    # 1-1. MARKETING_VERSION 일관성 (앱 + 위젯 4개 빌드 설정)
    pbx_path = REPO_ROOT / "Controllers/Controllers.xcodeproj/project.pbxproj"
    pbx_text = pbx_path.read_text(encoding="utf-8")
    # iOS 앱·위젯 빌드 설정만 본다. macOS 타깃(SDKROOT = macosx)과 테스트 타깃은 버전을 따로 관리한다.
    app_versions = []
    for block in pbx_text.split("isa = XCBuildConfiguration;")[1:]:
        block = block.split("name = ", 1)[0]
        bundle = re.search(r"PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);", block)
        ver = re.search(r"MARKETING_VERSION = ([^;]+);", block)
        if not bundle or not ver or "SDKROOT = macosx;" in block:
            continue
        if bundle.group(1).strip('"') in ("com.arex.achaCharge", "com.arex.achaCharge.widget"):
            app_versions.append(ver.group(1))
    unique_app_versions = sorted(set(app_versions))
    if len(unique_app_versions) == 1 and len(app_versions) == 4:
        version = unique_app_versions[0]
        runner.ok(f"MARKETING_VERSION consistent across app & widget configs ({version}, 4 entries)")
    else:
        version = unique_app_versions[0] if unique_app_versions else ""
        runner.fail(f"MARKETING_VERSION mismatch in project.pbxproj: iOS app/widget values={app_versions}")

    # 1-2. UI 테스트 버전 어서션 일치 여부
    ui_test_path = REPO_ROOT / "Controllers/ControllersUITests/AppearanceTests.swift"
    ui_test_text = ui_test_path.read_text(encoding="utf-8")
    if version and f'"v{version}"' in ui_test_text:
        runner.ok(f"AppearanceTests.swift checks v{version}")
    else:
        runner.fail(f'AppearanceTests.swift does not assert "v{version}"')

    # 1-3. 9개 언어 Localizable.strings 문법(plutil) + 키 100% 일치 + 중복 키 검사
    sf_base = REPO_ROOT / "Controllers/Controllers/Supporting Files"
    key_re = re.compile(r'^\s*"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)"\s*;', re.M)
    locale_keys = {}
    for lang in APP_LOCALES:
        p = sf_base / f"{lang}.lproj" / "Localizable.strings"
        if not p.exists():
            runner.fail(f"Missing {p.relative_to(REPO_ROOT)}")
            continue
        if sys.platform == "darwin":
            r = subprocess.run(["plutil", "-lint", str(p)], capture_output=True, text=True)
            if r.returncode != 0:
                runner.fail(f"plutil -lint failed for {lang}: {r.stdout.strip()} {r.stderr.strip()}")
        keys = [m.group(1) for m in key_re.finditer(p.read_text(encoding="utf-8"))]
        if len(keys) != len(set(keys)):
            dupes = sorted({k for k in keys if keys.count(k) > 1})
            runner.fail(f"Duplicate keys in {lang}.lproj/Localizable.strings: {dupes}")
        locale_keys[lang] = set(keys)

    if "ko" in locale_keys:
        ko_keys = locale_keys["ko"]
        parity_ok = True
        for lang, keys in locale_keys.items():
            missing = sorted(ko_keys - keys)
            extra = sorted(keys - ko_keys)
            if missing or extra:
                parity_ok = False
                runner.fail(f"{lang}.lproj key parity mismatch: missing={missing}, extra={extra}")
        if parity_ok and len(locale_keys) == len(APP_LOCALES):
            runner.ok(f"All 9 Localizable.strings valid & 100% key parity ({len(ko_keys)} keys each)")

        # 1-4. Swift 소스 내 "...".localized 리터럴 누락 검사
        loc_re = re.compile(r'"([^"]+)"\.localized')
        swift_keys = set()
        for sf in (REPO_ROOT / "Controllers/Controllers/Sources").rglob("*.swift"):
            for m in loc_re.finditer(sf.read_text(encoding="utf-8")):
                swift_keys.add(m.group(1))
        missing_swift = sorted(swift_keys - ko_keys)
        if not missing_swift:
            runner.ok(f"All {len(swift_keys)} Swift .localized literals exist in Localizable.strings")
        else:
            runner.fail(f"Missing keys in Localizable.strings referenced by Swift: {missing_swift}")

    # 1-5. 민감 파일 git 추적 여부 검사
    tracked = subprocess.run(["git", "ls-files"], cwd=REPO_ROOT, capture_output=True, text=True)
    if tracked.returncode == 0:
        bad = [f for f in tracked.stdout.splitlines() if f.endswith((".p8", ".env", ".keystore", ".jks"))]
        if not bad:
            runner.ok("No secret/key files tracked in git")
        else:
            runner.fail(f"Sensitive files tracked in git: {bad}")

    return version


def png_info(path: pathlib.Path):
    data = path.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    w, h, _bit_depth, color_type = struct.unpack(">IIBB", data[16:26])
    # color_type 2 = Truecolour RGB (no alpha), 6 = RGBA
    return w, h, color_type


def check_store_dir(runner: CheckRunner, store_dir: pathlib.Path):
    print(f"\n== 2. Local Store Screenshot Assets ({store_dir}) ==")
    if not store_dir.exists():
        runner.fail(f"Store screenshot directory does not exist: {store_dir}")
        return

    # iPad 하위 폴더 또는 루트 확인
    for label, sub, valid_sizes in [
        ("iPhone 6.9\"", store_dir, {(1320, 2868), (1290, 2796)}),
        ("iPad 13\"", store_dir / "ipad", {(2048, 2732), (2064, 2752)}),
    ]:
        if not sub.exists():
            runner.warn(f"{label} directory not present at {sub}")
            continue
        ok_locales = 0
        for loc in ASC_LOCALES:
            loc_dir = sub / loc
            pngs = sorted(loc_dir.glob("*.png")) if loc_dir.exists() else []
            if len(pngs) < 3:
                runner.fail(f"{label} [{loc}]: found {len(pngs)} PNGs (need >= 3)")
                continue
            bad_files = []
            for p in pngs:
                info = png_info(p)
                if not info or (info[0], info[1]) not in valid_sizes or info[2] == 6:
                    bad_files.append(f"{p.name}({info})")
            if bad_files:
                runner.fail(f"{label} [{loc}]: invalid dimensions or alpha channel: {bad_files}")
            else:
                ok_locales += 1
        if ok_locales == len(ASC_LOCALES):
            runner.ok(f"{label}: all 9 locales valid RGB PNGs with exact App Store dimensions")


def make_asc_jwt() -> str:
    def b64url(d: bytes) -> str:
        return base64.urlsafe_b64encode(d).rstrip(b"=").decode("ascii")

    def der_to_rs(der: bytes, size: int = 32) -> bytes:
        i = 2 + (der[1] & 0x7F if der[1] & 0x80 else 0)
        rl = der[i + 1]
        r = der[i + 2 : i + 2 + rl]
        i += 2 + rl
        sl = der[i + 1]
        s = der[i + 2 : i + 2 + sl]
        return r.lstrip(b"\x00").rjust(size, b"\x00") + s.lstrip(b"\x00").rjust(size, b"\x00")

    now = int(time.time())
    h = b64url(json.dumps({"alg": "ES256", "kid": ASC_KEY_ID, "typ": "JWT"}, separators=(",", ":")).encode())
    p = b64url(json.dumps({"iss": ASC_ISSUER_ID, "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"}, separators=(",", ":")).encode())
    sig = b64url(der_to_rs(subprocess.check_output(["openssl", "dgst", "-sha256", "-sign", ASC_KEY_PATH], input=f"{h}.{p}".encode())))
    return f"{h}.{p}.{sig}"


def check_asc(runner: CheckRunner, target_version: str):
    print(f"\n== 3. App Store Connect Preflight Gate (iOS {target_version}) ==")
    if not os.path.exists(ASC_KEY_PATH):
        runner.fail(f"ASC private key not found at {ASC_KEY_PATH}")
        return

    token = make_asc_jwt()

    def api_get(path: str):
        req = urllib.request.Request(
            f"https://api.appstoreconnect.apple.com{path}",
            headers={"Authorization": f"Bearer {token}"},
        )
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.loads(r.read().decode("utf-8"))

    vers = api_get(f"/v1/apps/{ASC_APP_ID}/appStoreVersions?filter[platform]=IOS&limit=10")["data"]
    ver = next((v for v in vers if v["attributes"].get("versionString") == target_version), None)
    if not ver:
        runner.fail(f"App Store version iOS {target_version} not found in ASC")
        return

    vid = ver["id"]
    state = ver["attributes"].get("appStoreState")
    runner.ok(f"Found ASC iOS {target_version} (id={vid}, state={state}, releaseType={ver['attributes'].get('releaseType')})")

    # 3-1. 연결된 빌드 검증
    try:
        build_res = api_get(f"/v1/appStoreVersions/{vid}/build")
        b = build_res.get("data")
    except urllib.error.HTTPError:
        b = None
    if not b:
        runner.fail(f"No build attached to iOS {target_version}")
    else:
        ba = b["attributes"]
        if ba.get("processingState") == "VALID" and ba.get("usesNonExemptEncryption") is not None:
            runner.ok(f"Attached build #{ba.get('version')} is VALID (usesNonExemptEncryption={ba.get('usesNonExemptEncryption')})")
        else:
            runner.fail(f"Attached build #{ba.get('version')} not ready: state={ba.get('processingState')}, enc={ba.get('usesNonExemptEncryption')}")

    # 3-2. 9개 로케일 whatsNew + iPhone & iPad 스크린샷 완전성 + 레거시 iPad 세트 잔류 차단
    locs = api_get(f"/v1/appStoreVersions/{vid}/appStoreVersionLocalizations?limit=20")["data"]
    loc_map = {item["attributes"]["locale"]: item for item in locs}
    missing_locs = [l for l in ASC_LOCALES if l not in loc_map]
    if missing_locs:
        runner.fail(f"Missing ASC localizations: {missing_locs}")

    iphone_ok = 0
    ipad_ok = 0
    whats_new_ok = 0

    for locale in ASC_LOCALES:
        item = loc_map.get(locale)
        if not item:
            continue
        loc_id = item["id"]
        if (item["attributes"].get("whatsNew") or "").strip():
            whats_new_ok += 1
        else:
            runner.fail(f"[{locale}] whatsNew is empty")

        sets = api_get(f"/v1/appStoreVersionLocalizations/{loc_id}/appScreenshotSets?limit=20")["data"]
        sets_by_type = {s["attributes"]["screenshotDisplayType"]: s["id"] for s in sets}

        # 레거시 세트 잔류 검사
        for legacy in FORBIDDEN_LEGACY_DISPLAY_TYPES:
            if legacy in sets_by_type:
                shots = api_get(f"/v1/appScreenshotSets/{sets_by_type[legacy]}/appScreenshots?limit=20")["data"]
                if shots:
                    runner.fail(f"[{locale}] Legacy screenshot set {legacy} still has {len(shots)} outdated screenshots (must be empty)")

        # 필수 iPhone + iPad 세트 검사
        for dtype, min_count in REQUIRED_ASC_DISPLAY_TYPES.items():
            if dtype not in sets_by_type:
                runner.fail(f"[{locale}] Missing required screenshot set {dtype}")
                continue
            shots = api_get(f"/v1/appScreenshotSets/{sets_by_type[dtype]}/appScreenshots?limit=20")["data"]
            complete = [s for s in shots if s["attributes"].get("assetDeliveryState", {}).get("state") == "COMPLETE"]
            not_complete = [s["attributes"].get("fileName") for s in shots if s["attributes"].get("assetDeliveryState", {}).get("state") != "COMPLETE"]
            if len(complete) < min_count:
                runner.fail(f"[{locale}] {dtype}: only {len(complete)} COMPLETE screenshots (need >= {min_count})")
            elif not_complete:
                runner.fail(f"[{locale}] {dtype}: screenshots not COMPLETE yet: {not_complete}")
            else:
                if dtype == "APP_IPHONE_67":
                    iphone_ok += 1
                elif dtype == "APP_IPAD_PRO_3GEN_129":
                    ipad_ok += 1

    if whats_new_ok == len(ASC_LOCALES):
        runner.ok("All 9 locales have non-empty whatsNew release notes")
    if iphone_ok == len(ASC_LOCALES):
        runner.ok("All 9 locales have valid COMPLETE APP_IPHONE_67 (iPhone 6.9\") screenshots")
    if ipad_ok == len(ASC_LOCALES):
        runner.ok("All 9 locales have valid COMPLETE APP_IPAD_PRO_3GEN_129 (iPad 13\") screenshots & 0 legacy iPad sets")


def main():
    parser = argparse.ArgumentParser(description="AchaCharge iOS Release Preflight Lint")
    parser.add_argument("--local", action="store_true", help="Run local version, localization, and git hygiene checks")
    parser.add_argument("--store-dir", type=pathlib.Path, help="Validate local store screenshot assets directory")
    parser.add_argument("--asc", type=str, metavar="VERSION", help="Run App Store Connect pre-submission checks for iOS VERSION")
    args = parser.parse_args()

    if not (args.local or args.store_dir or args.asc):
        args.local = True

    runner = CheckRunner()
    if args.local:
        check_local(runner)
    if args.store_dir:
        check_store_dir(runner, args.store_dir)
    if args.asc:
        check_asc(runner, args.asc)

    print("\n== Summary ==")
    print(f"Errors: {len(runner.errors)}, Warnings: {len(runner.warnings)}")
    if runner.errors:
        print("\nBLOCKED — Fix all [FAIL] items before submitting to App Store Review:")
        for e in runner.errors:
            print(f"  - {e}")
        sys.exit(1)
    print("ALL PREFLIGHT CHECKS PASSED!")


if __name__ == "__main__":
    main()
