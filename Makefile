# Nurse Vault — build & test gates.
#
#   make test        # Core + LLM package gates (fast, no simulator)
#   make all         # full standing gate: Core + LLM + app unit + watch UI +
#                    # iOS UI (mirrors scripts/run_all_tests.sh; the UI stages
#                    # erase + boot their simulators, so allow ~40 min)
#   make build-ios   # unsigned iOS build, generic destination
#   make build-watch # unsigned watchOS build, generic destination
#   make build-mac   # unsigned macOS build, generic destination
#   make builds      # all three platform builds
#   make intents     # regenerate App Intents from the native catalog
#   make intents-check
#   make clean       # remove local package build products only
#
# Simulator-dependent targets need the devices the scripts document
# (iPhone 18 Pro / Apple Watch Series 12 46mm, watchOS 27) and, for the
# app unit tests, the assembled llama.xcframework — see
# scripts/fetch_llama_artifact.sh.

.PHONY: all test test-core test-llm build-ios build-watch build-mac builds unit watch-ui ios-ui intents intents-check clean

test: test-core test-llm

test-core:
	cd Packages/NurseVaultCore && swift test

test-llm:
	cd Packages/NurseVaultLLM && swift test

unit:
	xcodebuild test -project NurseVault.xcodeproj -scheme NurseVault \
	  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
	  -only-testing:NurseVaultTests

watch-ui:
	./scripts/run_watch_ui_tests.sh

ios-ui:
	./scripts/run_ui_tests.sh

# The full standing gate (fifth-pass audit, 2026-12-23: the iOS UI suite joined
# after it became reproducible — fresh-erase runner + the test06 order fix).
# IOS_UI=0 skips the iOS stage for a faster pass.
all: test unit watch-ui ios-ui

build-ios:
	xcodebuild -scheme NurseVault -destination generic/platform=iOS \
	  -configuration Debug CODE_SIGNING_ALLOWED=NO build

# The NurseVault scheme's first buildable is the iOS app, so a bare
# generic/platform=watchOS destination fails to resolve; build the
# watch scheme (as scripts/run_watch_ui_tests.sh does).
build-watch:
	xcodebuild -scheme "NurseVault Watch" -destination generic/platform=watchOS \
	  -configuration Debug CODE_SIGNING_ALLOWED=NO build

build-mac:
	xcodebuild -scheme NurseVault -destination generic/platform=macOS \
	  -configuration Debug CODE_SIGNING_ALLOWED=NO build

builds: build-ios build-watch build-mac

intents:
	python3 scripts/generate_calc_intents.py

intents-check:
	python3 scripts/generate_calc_intents.py --check

clean:
	cd Packages/NurseVaultCore && swift package clean
	cd Packages/NurseVaultLLM && swift package clean
