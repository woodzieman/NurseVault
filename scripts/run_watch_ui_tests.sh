#!/bin/bash
# Reproducible gate for the watch UI-test suite.
#
# The watchOS simulator accumulates state across UI-test sessions (installed
# app state, caches), and the home list's lazy SwiftUI rendering gets
# progressively less deterministic as a result. Erasing and re-booting the
# device before each run keeps the suite reproducible:
#
#   ./scripts/run_watch_ui_tests.sh
#
# Device: Apple Watch Series 12 (46mm), watchOS 27 simulator.
set -uo pipefail

UDID="${WATCH_SIM_UDID:-E7B2472A-9FEC-4B81-8F5D-965474CF678E}"
cd "$(dirname "$0")/.." || exit 1

xcrun simctl erase "$UDID" || exit 1
xcrun simctl boot "$UDID" || exit 1
xcrun simctl bootstatus "$UDID" -b || exit 1

rm -rf /tmp/watchuitests.xcresult
xcodebuild test -scheme "NurseVault Watch" -project NurseVault.xcodeproj \
  -destination "platform=watchOS Simulator,id=$UDID" \
  -resultBundlePath /tmp/watchuitests.xcresult | tail -40
rc=${PIPESTATUS[0]}

echo "--- results ---"
xcrun xcresulttool get test-results tests --path /tmp/watchuitests.xcresult 2>/dev/null \
  | python3 -c '
import json, sys
d = json.load(sys.stdin)
fails = 0
def walk(n):
    global fails
    if n.get("nodeType") == "Test Case":
        r = n.get("result")
        print(r, ":", n.get("name", ""))
        if r != "Passed":
            fails += 1
    for c in n.get("children", []) or []:
        walk(c)
for s in d.get("testNodes", []):
    walk(s)
sys.exit(1 if fails else 0)'
exit $?
