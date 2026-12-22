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
xcodebuild test \
  -project NurseVault.xcodeproj \
  -scheme NurseVault \
  -destination "platform=iOS Simulator,name=${SIM_NAME}" \
  -only-testing:NurseVaultUITests \
  "$@"
