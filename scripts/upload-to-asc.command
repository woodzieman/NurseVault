#!/bin/bash
# Double-click to archive + sign + upload the current version to App Store
# Connect (TestFlight). Runs `fastlane upload`: build_app (app-store export)
# then upload_to_app_store (skip_metadata — push "What's New" separately with
# `fastlane upload_metadata` from Terminal if you changed it).
#
# Must run from Terminal/Finder: the Studio process is detached from the login
# keychain and fails signing ("No signing certificate / No Accounts") — same
# workaround as the v5.17.1 upload.
cd "$(dirname "$0")/.." || exit 1
fastlane upload
status=$?
echo
if [ $status -eq 0 ]; then
  echo "Upload finished. Apple processing takes ~10-20 min; the build then"
  echo "appears under TestFlight (internal testers get it immediately)."
else
  echo "fastlane upload exited with status $status — see the output above."
fi
read -r -p "Press Return to close this window…"
