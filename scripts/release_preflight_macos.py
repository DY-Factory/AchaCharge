#!/usr/bin/env python3
"""
AchaCharge macOS Release Preflight Lint (iOS 스크립트와 독립)

macOS 타깃 설정(MenuBar LSUIElement, Sandbox Bluetooth/USB, ControllerKit 링크),
로컬 Mac App Store 16:10 스크린샷(APP_DESKTOP), App Store Connect MAC_OS 버전 상태를 검증합니다.

Usage:
  # 1) 로컬 macOS 타깃·권한·위생 검사
  python3 scripts/release_preflight_macos.py --local

  # 2) 로컬 Mac App Store 16:10 스크린샷 자산 검사
  python3 scripts/release_preflight_macos.py --local --store-dir ../AchaCharge-store/macos-1.0

  # 3) App Store Connect MAC_OS 원격 상태 검사
  python3 scripts/release_preflight_macos.py --local --asc 1.0
"""

import argparse
import base64
import json
import os
import pathlib
import plistlib
import re
import struct
import subprocess
import sys
import time
import urllib.error
import urllib.request

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
DEFAULT_APP_ID = "6450749898"
ASC_ISSUER_ID = "cd060432-ecc7-4617-9a1c-556b19233ca7"
ASC_KEY_ID = "8WZHQN99ST"
ASC_KEY_PATH = os.path.expanduser(f"~/.appstoreconnect/private_keys/AuthKey_{ASC_KEY_ID}.p8")

VALID_MAC_DESKTOP_SIZES = {
    (2880, 1800),
    (2560, 1600),
    (1440, 900),
    (1280, 800),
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
    print("\n== 1. Local macOS Target & Entitlements Checks ==")

    pbx_path = REPO_ROOT / "Controllers/Controllers.xcodeproj/project.pbxproj"
    pbx = pbx_path.read_text(encoding="utf-8")

    # 1-1. Menu Bar Agent 설정 (LSUIElement = YES) 확인
    lsui_count = pbx.count("INFOPLIST_KEY_LSUIElement = YES;")
    if lsui_count >= 2:
        runner.ok(f"Controllers-macOS has INFOPLIST_KEY_LSUIElement = YES ({lsui_count} configs)")
    else:
        runner.fail(f"Expected INFOPLIST_KEY_LSUIElement = YES in Debug & Release macOS configs (found {lsui_count})")

    # 1-2. Storyboard 제거 확인 (SwiftUI @main App 사용)
    if "INFOPLIST_KEY_NSMainStoryboardFile" not in pbx:
        runner.ok("No legacy NSMainStoryboardFile in Controllers-macOS")
    else:
        runner.fail("Legacy INFOPLIST_KEY_NSMainStoryboardFile still present in project.pbxproj")

    # 1-3. ControllerKit 연결 확인
    if "AC2026120700000000000005 /* ControllerKit in Frameworks */" in pbx:
        runner.ok("ControllerKit linked to Controllers-macOS target")
    else:
        runner.fail("ControllerKit framework linkage missing for Controllers-macOS")

    # 1-4. macOS Entitlements (App Sandbox + Bluetooth + USB) 확인
    ent_path = REPO_ROOT / "Controllers/Controllers-macOS/Controllers_macOS.entitlements"
    if not ent_path.exists():
        runner.fail(f"Missing {ent_path.relative_to(REPO_ROOT)}")
    else:
        ent = plistlib.loads(ent_path.read_bytes())
        for key in ("com.apple.security.app-sandbox", "com.apple.security.device.bluetooth", "com.apple.security.device.usb"):
            if ent.get(key) is True:
                runner.ok(f"Entitlement enabled: {key}")
            else:
                runner.fail(f"Missing or false entitlement in Controllers_macOS.entitlements: {key}")

    # 1-5. macOS 소스 파일 존재 확인
    mac_dir = REPO_ROOT / "Controllers/Controllers-macOS"
    for fname in ("AchaChargeMacApp.swift", "MacControllerMonitor.swift", "MacNotificationManager.swift", "MenuBarContentView.swift", "MacTesterView.swift"):
        if (mac_dir / fname).exists():
            runner.ok(f"Found Controllers-macOS/{fname}")
        else:
            runner.fail(f"Missing Controllers-macOS/{fname}")

    # 1-6. 민감 파일 git 추적 여부
    tracked = subprocess.run(["git", "ls-files"], cwd=REPO_ROOT, capture_output=True, text=True)
    if tracked.returncode == 0:
        bad = [f for f in tracked.stdout.splitlines() if f.endswith((".p8", ".env", ".keystore", ".jks"))]
        if not bad:
            runner.ok("No secret/key files tracked in git")
        else:
            runner.fail(f"Sensitive files tracked in git: {bad}")


def png_info(path: pathlib.Path):
    data = path.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    w, h, _bit_depth, color_type = struct.unpack(">IIBB", data[16:26])
    return w, h, color_type


def check_store_dir(runner: CheckRunner, store_dir: pathlib.Path):
    print(f"\n== 2. Local Mac App Store Screenshot Assets ({store_dir}) ==")
    if not store_dir.exists():
        runner.fail(f"Store screenshot directory does not exist: {store_dir}")
        return

    locale_dirs = sorted([p for p in store_dir.iterdir() if p.is_dir() and p.name != "work"])
    if not locale_dirs:
        runner.fail(f"No locale folders found in {store_dir}")
        return

    ok_locales = 0
    for loc_dir in locale_dirs:
        pngs = sorted(loc_dir.glob("*.png"))
        if len(pngs) < 3:
            runner.fail(f"APP_DESKTOP [{loc_dir.name}]: found {len(pngs)} PNGs (need >= 3)")
            continue
        bad = []
        for p in pngs:
            info = png_info(p)
            if not info or (info[0], info[1]) not in VALID_MAC_DESKTOP_SIZES or info[2] == 6:
                bad.append(f"{p.name}({info})")
        if bad:
            runner.fail(f"APP_DESKTOP [{loc_dir.name}]: invalid size or RGBA alpha: {bad}")
        else:
            ok_locales += 1
    if ok_locales == len(locale_dirs):
        runner.ok(f"APP_DESKTOP: all {ok_locales} locale folder(s) valid 16:10 RGB PNGs ({[d.name for d in locale_dirs]})")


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


def check_asc(runner: CheckRunner, app_id: str, target_version: str, require_build: bool):
    print(f"\n== 3. App Store Connect macOS Preflight (App {app_id}, macOS {target_version}) ==")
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

    vers = api_get(f"/v1/apps/{app_id}/appStoreVersions?filter[platform]=MAC_OS&limit=10")["data"]
    ver = next((v for v in vers if v["attributes"].get("versionString") == target_version), None)
    if not ver:
        runner.fail(f"App Store version macOS {target_version} not found for app {app_id}")
        return

    vid = ver["id"]
    state = ver["attributes"].get("appStoreState")
    runner.ok(f"Found ASC macOS {target_version} (id={vid}, state={state}, releaseType={ver['attributes'].get('releaseType')})")

    # Build check (warning only unless --require-build)
    try:
        b = api_get(f"/v1/appStoreVersions/{vid}/build").get("data")
    except urllib.error.HTTPError:
        b = None
    if not b:
        if require_build:
            runner.fail(f"No macOS build attached to {target_version}")
        else:
            runner.warn(f"No macOS build attached yet to {target_version} (pass --require-build before submission)")
    else:
        ba = b["attributes"]
        if ba.get("processingState") == "VALID" and ba.get("usesNonExemptEncryption") is not None:
            runner.ok(f"Attached macOS build #{ba.get('version')} is VALID")
        else:
            runner.fail(f"Attached macOS build #{ba.get('version')} not ready: state={ba.get('processingState')}, enc={ba.get('usesNonExemptEncryption')}")

    # Localizations & APP_DESKTOP screenshot check
    locs = api_get(f"/v1/appStoreVersions/{vid}/appStoreVersionLocalizations?limit=20")["data"]
    if not locs:
        runner.fail("No macOS localizations found")
        return

    desktop_ok = 0
    for item in sorted(locs, key=lambda x: x["attributes"]["locale"]):
        locale = item["attributes"]["locale"]
        loc_id = item["id"]
        sets = api_get(f"/v1/appStoreVersionLocalizations/{loc_id}/appScreenshotSets?limit=10")["data"]
        sets_by_type = {s["attributes"]["screenshotDisplayType"]: s["id"] for s in sets}
        if "APP_DESKTOP" not in sets_by_type:
            runner.fail(f"[{locale}] Missing required macOS screenshot set APP_DESKTOP")
            continue
        shots = api_get(f"/v1/appScreenshotSets/{sets_by_type['APP_DESKTOP']}/appScreenshots?limit=20")["data"]
        complete = [s for s in shots if s["attributes"].get("assetDeliveryState", {}).get("state") == "COMPLETE"]
        not_complete = [s["attributes"].get("fileName") for s in shots if s["attributes"].get("assetDeliveryState", {}).get("state") != "COMPLETE"]
        if len(complete) < 3:
            runner.fail(f"[{locale}] APP_DESKTOP: only {len(complete)} COMPLETE screenshots (need >= 3)")
        elif not_complete:
            runner.fail(f"[{locale}] APP_DESKTOP: screenshots not COMPLETE yet: {not_complete}")
        else:
            desktop_ok += 1
            runner.ok(f"[{locale}] APP_DESKTOP: {len(complete)} COMPLETE screenshots")

    if desktop_ok == len(locs):
        runner.ok(f"All {len(locs)} macOS localization(s) have valid COMPLETE APP_DESKTOP screenshots")


def main():
    parser = argparse.ArgumentParser(description="AchaCharge macOS Release Preflight Lint")
    parser.add_argument("--local", action="store_true", help="Check local macOS target config and entitlements")
    parser.add_argument("--store-dir", type=pathlib.Path, help="Check local 16:10 Mac App Store screenshot assets")
    parser.add_argument("--asc", type=str, metavar="VERSION", help="Check App Store Connect MAC_OS version")
    parser.add_argument("--app-id", type=str, default=DEFAULT_APP_ID, help="ASC App ID (default: 6450749898)")
    parser.add_argument("--require-build", action="store_true", help="Fail if no macOS build is attached yet")
    args = parser.parse_args()

    if not (args.local or args.store_dir or args.asc):
        args.local = True

    runner = CheckRunner()
    if args.local:
        check_local(runner)
    if args.store_dir:
        check_store_dir(runner, args.store_dir)
    if args.asc:
        check_asc(runner, args.app_id, args.asc, args.require_build)

    print("\n== Summary ==")
    print(f"Errors: {len(runner.errors)}, Warnings: {len(runner.warnings)}")
    if runner.errors:
        print("\nBLOCKED — Fix all [FAIL] items:")
        for e in runner.errors:
            print(f"  - {e}")
        sys.exit(1)
    print("ALL MACOS PREFLIGHT CHECKS PASSED!")


if __name__ == "__main__":
    main()
