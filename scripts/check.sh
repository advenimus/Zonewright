#!/bin/bash
# The one check command: lint, package tests with coverage, share page tests, then the app and
# contract helper builds.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== Lint"
swift format lint --strict --recursive App ContractHelper FixtureApp ZonewrightKit/Package.swift \
  ZonewrightKit/Sources ZonewrightKit/Tests

echo "== Package tests"
swift test --package-path ZonewrightKit --enable-code-coverage -Xswiftc -warnings-as-errors

echo "== Line coverage"
coverage_file="$(swift test --package-path ZonewrightKit --show-codecov-path)"
jq -r --arg sources "$PWD/ZonewrightKit/Sources/" '
  .data[0].files[]
  | select(.filename | startswith($sources))
  | "\(.summary.lines.covered)/\(.summary.lines.count)\t\(.filename | ltrimstr($sources))"
' "$coverage_file"

echo "== Share page tests"
node --test site/test/link.test.js

build() {
  xcodebuild build -quiet \
    -project Zonewright.xcodeproj \
    -scheme "$1" \
    -configuration Debug \
    -destination "platform=macOS,arch=$(uname -m)" \
    -derivedDataPath build/DerivedData \
    ZONEWRIGHT_STRICT=YES
}

echo "== App build"
build Zonewright

echo "== Licenses in the app"
packages=build/DerivedData/SourcePackages/checkouts
cmp LICENSE App/Licenses/Zonewright.license
cmp "$packages/KeyboardShortcuts/license" App/Licenses/KeyboardShortcuts.license
cmp "$packages/Sparkle/LICENSE" App/Licenses/Sparkle.license

echo "== Contract helper build"
build ContractHelper

echo "All checks passed."
