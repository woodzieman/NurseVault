#!/bin/bash
# One-command iOS UI-suite runner.
#
# Prerequisite (once per machine): scripts/fetch_llama_artifact.sh assembles
# Packages/NurseVaultLLM/Artifacts/llama.xcframework, including the
# iOS-Simulator slice the simulator build needs.
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild test \
  -project NurseVault.xcodeproj \
  -scheme NurseVault \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -only-testing:NurseVaultUITests \
  "$@"
