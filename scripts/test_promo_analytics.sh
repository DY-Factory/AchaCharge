#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -f "$tmp/check"; rmdir "$tmp"' EXIT
xcrun swiftc -parse-as-library -D DEBUG Controllers/Controllers/Sources/Extensions/StringKey+.swift \
  Controllers/Controllers/Sources/Models/ExperimentAnalytics.swift scripts/test_promo_analytics.swift -o "$tmp/check"
"$tmp/check"
