#!/bin/bash
# One-command iOS UI-suite runner.
#
# Prerequisite (once per machine): scripts/fetch_llama_artifact.sh assembles
# Packages/NurseVaultLLM/Artifacts/llama.xcframework, including the
# iOS-Simulator slice the simulator build needs.
set -euo pipefail
cd "$(dirname "$0")/.."
# Device overridable for machines without the default simulator name
# (e.g. IOS_SIM_NAME='iPhone 17 Pro' ./scripts/run_ui_tests.sh).
SIM_NAME="${IOS_SIM_NAME:-iPhone 18 Pro}"

# Fresh-device erase before each run (mirrors run_watch_ui_tests.sh): the
# suite assumes first-launch store state — test01's store-load wait and
# test06's tour gate. Accumulated state from earlier runs was observed to
# fail test01's Code Blue seeding wait on a dirty device (2026-12-23).
# Erase only when the UDID is known: the default device's, or an explicit
# IOS_SIM_UDID. Skip entirely with IOS_SKIP_ERASE=1.
# iPhone 18 Pro — recreated 2026-12-30 after the Xcode 27.3 / iOS 27.0
# runtime update invalidated the previous device and its UDID.
DEFAULT_UDID="89CB8511-D98A-410A-AE11-D0D48400E9F4"
UDID="${IOS_SIM_UDID:-}"
if [ -z "$UDID" ] && [ "$SIM_NAME" = "iPhone 18 Pro" ]; then
  UDID="$DEFAULT_UDID"
fi
if [ "${IOS_SKIP_ERASE:-0}" != "1" ]; then
  if [ -n "$UDID" ]; then
    # `simctl erase` fails with error 405 on a booted device — shut down
    # first (harmless when already shut down).
    xcrun simctl shutdown "$UDID" 2>/dev/null || true
    xcrun simctl erase "$UDID" || exit 1
  else
    echo "warning: no UDID for '$SIM_NAME' (set IOS_SIM_UDID) — skipping erase; suite assumes fresh state" >&2
  fi
fi

xcodebuild test \
  -project NurseVault.xcodeproj \
  -scheme NurseVault \
  -destination "platform=iOS Simulator,name=${SIM_NAME}" \
  -only-testing:NurseVaultUITests \
  "$@"
