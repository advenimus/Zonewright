#!/bin/bash
# Builds a Release copy with the signing set in Config/Local.xcconfig and puts it in ~/Applications.
#
#   scripts/install-local.sh               builds and installs
#   scripts/install-local.sh --build-only  only builds
set -euo pipefail
cd "$(dirname "$0")/.."

case "${1:-}" in
  "" | --build-only) ;;
  *)
    echo "Use no option, or --build-only." >&2
    exit 2
    ;;
esac

xcodebuild build -quiet \
  -project Zonewright.xcodeproj \
  -scheme Zonewright \
  -configuration Release \
  -destination "generic/platform=macOS" \
  -derivedDataPath build/DerivedData

built="$PWD/build/DerivedData/Build/Products/Release/Zonewright.app"
codesign --verify --strict "$built"
echo "Built $built"

entitlements="$(codesign --display --entitlements - --xml "$built" 2>/dev/null)"
if [[ "$entitlements" == *com.apple.security.get-task-allow* ]]; then
  echo "This build lets other programs attach to it and use its access. It will not be installed." >&2
  echo "Check CODE_SIGN_INJECT_BASE_ENTITLEMENTS in Config/Release.xcconfig." >&2
  exit 1
fi
if [[ "$entitlements" != *com.apple.developer.ubiquity-kvstore-identifier* ]]; then
  echo "Warning: this build has no iCloud entitlement, so it cannot sync." >&2
  echo "Set it up in Config/Local.xcconfig. See Config/Local.example.xcconfig." >&2
fi
signature="$(codesign --display --verbose=2 "$built" 2>&1)"
if [[ "$signature" == *"Signature=adhoc"* ]]; then
  echo "Warning: this build is signed ad hoc, so macOS forgets its access after each install." >&2
  echo "Set up signing in Config/Local.xcconfig. See README.md." >&2
fi

if [[ "${1:-}" == "--build-only" ]]; then
  exit 0
fi

folder="$HOME/Applications"
installed="$folder/Zonewright.app"
if pgrep -f "$installed/Contents/MacOS/" >/dev/null; then
  echo "Zonewright is running. Quit it from its menu, then run this again." >&2
  exit 1
fi

mkdir -p "$folder"
incoming="$(mktemp -d "$folder/.zonewright-install.XXXXXX")"
trap 'rm -rf "$incoming"' EXIT
ditto "$built" "$incoming/Zonewright.app"
rm -rf "$installed"
mv "$incoming/Zonewright.app" "$installed"
echo "Installed $installed"
