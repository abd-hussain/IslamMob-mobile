#!/usr/bin/env bash
# Runs the iPhone start tests (ios/RunnerTests) on a simulator, inside both apps:
# Islam Mob Dev (scheme dev) and Islam Mob (scheme Runner).
#
#   bash scripts/test_ios_start.sh          both apps
#   bash scripts/test_ios_start.sh dev      only the development app
#   bash scripts/test_ios_start.sh prod     only the app in the stores
#
# IOS_VERSION=27 runs them on another iOS. SIMULATOR=<id> picks the simulator yourself.
set -euo pipefail
cd "$(dirname "$0")/.."

# fvm on a developer's Mac, plain flutter on GitHub, which installs the pinned version.
if [ -z "${FLUTTER:-}" ]; then
  if command -v fvm >/dev/null; then FLUTTER="fvm flutter"; else FLUTTER="flutter"; fi
fi

case "${1:-both}" in
  both) APPS="dev prod" ;;
  dev | prod) APPS="$1" ;;
  *) echo "Usage: bash $0 [dev|prod]" >&2; exit 2 ;;
esac

IOS_VERSION=${IOS_VERSION:-26}

# An iPhone with that iOS: the one that is already on, else the newest.
find_simulator() {
  xcrun simctl list devices available --json | python3 -I -c '
import json, sys

prefix = "com.apple.CoreSimulator.SimRuntime.iOS-"
found = []
for runtime, devices in json.load(sys.stdin)["devices"].items():
    if not runtime.startswith(prefix):
        continue
    version = [int(part) for part in runtime[len(prefix):].split("-")]
    if version[0] != int(sys.argv[1]):
        continue
    for device in devices:
        if device["name"].startswith("iPhone"):
            found.append((device["state"] == "Booted", version, device["name"], device["udid"]))
if not found:
    sys.exit("No iPhone simulator with iOS " + sys.argv[1] + ". Add one in Xcode, or set IOS_VERSION.")
print(max(found)[3])
' "$IOS_VERSION"
}

SIMULATOR=${SIMULATOR:-$(find_simulator)}

# run_tests <Xcode scheme> [flutter build options]
run_tests() {
  local scheme=$1
  shift
  # Writes the Flutter settings of this app and installs the pods. Xcode does the build.
  $FLUTTER build ios --config-only --simulator --debug "$@" &&
    xcodebuild test \
      -workspace ios/Runner.xcworkspace \
      -scheme "$scheme" \
      -destination "platform=iOS Simulator,id=$SIMULATOR" \
      -only-testing:RunnerTests \
      -parallel-testing-enabled NO
}

RESULTS=""
FAILED=0
for APP in $APPS; do
  echo "==> Start tests, $APP app, iOS $IOS_VERSION, simulator $SIMULATOR"
  if [ "$APP" = dev ]; then
    if run_tests dev --flavor dev; then RESULT=passed; else RESULT=FAILED; FAILED=1; fi
  else
    if run_tests Runner; then RESULT=passed; else RESULT=FAILED; FAILED=1; fi
  fi
  RESULTS="$RESULTS\n$APP: $RESULT"
done

printf "\niPhone start tests, iOS %s$RESULTS\n" "$IOS_VERSION"
exit "$FAILED"
