#!/bin/bash
# Runs the desktop contract suite against real macOS, from a signed helper app with its own access.
# It opens a few test windows, moves only those, and closes them.
#
#   scripts/contract-tests.sh        runs the checks the helper has access for
#   scripts/contract-tests.sh --ask  shows how to give the helper access, then waits for it
#   scripts/contract-tests.sh --drag drags the test windows with the real pointer. It runs only when
#                                    nobody has touched the Mac for 5 minutes, and stops at once if
#                                    someone does
set -euo pipefail
cd "$(dirname "$0")/.."

case "${1:-}" in
  "" | --ask | --drag) ;;
  *)
    echo "Use no option, --ask or --drag." >&2
    exit 2
    ;;
esac

if [[ ! -f Config/Local.xcconfig ]]; then
  echo "Note: without Config/Local.xcconfig macOS forgets the access after each rebuild." >&2
fi

echo "== Build"
xcodebuild build -quiet \
  -project Zonewright.xcodeproj \
  -scheme ContractHelper \
  -configuration Debug \
  -destination "platform=macOS,arch=$(uname -m)" \
  -derivedDataPath build/DerivedData

helper="$PWD/build/DerivedData/Build/Products/Debug/Zonewright Contract Tests.app"
output="$(mktemp -t zonewright-contract)"
launched=""
reader=""
clean_up() {
  # The helper runs apart from this shell, and its fixture app quits with it.
  pkill -f "$helper/Contents/MacOS/" || true
  for process in $launched $reader; do
    kill "$process" 2>/dev/null || true
    wait "$process" 2>/dev/null || true
  done
  rm -f "$output"
}
trap clean_up EXIT
trap 'exit 130' INT TERM

echo "== Contract tests on this Mac"
# Launching it as an app, not as a child of this shell, keeps its access separate from the terminal's.
open -g -n -W --stdout "$output" --stderr "$output" "$helper" --args "$@" &
launched=$!
tail -n +1 -f "$output" &
reader=$!
wait "$launched"
sleep 1

grep -q "^RESULT passed" "$output"
