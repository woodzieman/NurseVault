#!/bin/bash
# fetch_llama_artifact.sh — assemble the llama.xcframework NurseVaultLLM links.
#
# Why this exists:
#   The official llama.cpp release xcframework ships only device (ios-arm64)
#   and macOS slices — no iOS-Simulator slice — so with the remote artifact
#   alone the app cannot build for Simulator, and UI tests (which require one)
#   cannot run. This script assembles a combined xcframework:
#     * device slice    — the official, SHA-256-verified release binary
#     * simulator slice — built from the SAME pinned tag, CPU-only (the device
#                         slice keeps Metal for shipping; the simulator slice
#                         is test-only)
#
# Usage:    scripts/fetch_llama_artifact.sh        (idempotent)
# Needs:    cmake (brew install cmake), Xcode, network on first run (~5-10 min)
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
TAG=b13037
URL="https://github.com/ggml-org/llama.cpp/releases/download/${TAG}/llama-${TAG}-xcframework.zip"
EXPECTED_SHA="be6ddb1ccfcc7d6d8b7ce98a4fad12911ffbc2bdb49a4fdb96875c57369817fa"
OUT="$REPO/Packages/NurseVaultLLM/Artifacts/llama.xcframework"
CACHE="$REPO/.build-cache"
SIM_FW="$CACHE/sim/llama.framework"

# --- already assembled with a simulator slice? -------------------------------
if [ -d "$OUT" ] && ls "$OUT" | grep -qi simulator; then
    echo "llama.xcframework already assembled with a simulator slice — nothing to do."
    exit 0
fi

command -v cmake >/dev/null || { echo "error: cmake is required (brew install cmake)" >&2; exit 1; }
command -v xcodebuild >/dev/null || { echo "error: Xcode is required" >&2; exit 1; }

mkdir -p "$CACHE"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# --- 1. official device slice (checksum-verified) -----------------------------
echo "Downloading official ${TAG} xcframework…"
curl -sL -o "$TMP/llama-xcframework.zip" "$URL"
echo "${EXPECTED_SHA}  ${TMP}/llama-xcframework.zip" | shasum -a 256 -c - >/dev/null \
    || { echo "error: checksum mismatch — aborting (do not trust this artifact)" >&2; exit 1; }
unzip -q "$TMP/llama-xcframework.zip" -d "$TMP/official"
DEVICE_FW="$(find "$TMP/official" -type d -name llama.framework -path '*ios-arm64*' | head -1)"
[ -n "$DEVICE_FW" ] || { echo "error: device framework not found in official zip" >&2; exit 1; }
MACOS_FW="$(find "$TMP/official" -type d -name llama.framework -path '*macos*' | head -1)"
[ -n "$MACOS_FW" ] || { echo "error: macOS framework not found in official zip" >&2; exit 1; }

# --- 2. simulator slice: build from the pinned tag ----------------------------
SRC="$CACHE/llama-src"
[ -d "$SRC/.git" ] || git clone --depth 1 --branch "$TAG" https://github.com/ggml-org/llama.cpp.git "$SRC"
if [ ! -f "$SIM_FW/llama" ]; then
    echo "Building the simulator slice (first run: a few minutes)…"
    BUILD="$CACHE/llama-sim-build"
    cmake -S "$SRC" -B "$BUILD" -G "Unix Makefiles" \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT=iphonesimulator -DCMAKE_OSX_ARCHITECTURES=arm64 \
        -DCMAKE_OSX_DEPLOYMENT_TARGET=17.0 \
        -DBUILD_SHARED_LIBS=ON -DGGML_METAL=OFF -DLLAMA_BUILD_IS_DEV=OFF \
        -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_TOOLS=OFF -DLLAMA_BUILD_EXAMPLES=OFF \
        -DLLAMA_BUILD_SERVER=OFF -DLLAMA_BUILD_APP=OFF >/dev/null
    cmake --build "$BUILD" --target llama -j 8 >/dev/null
    DYLIB="$(find "$BUILD" -name libllama.dylib | head -1)"
    [ -n "$DYLIB" ] || { echo "error: libllama.dylib not found after build" >&2; exit 1; }
    # Bundle as llama.framework mirroring the official structure exactly:
    # same public headers, same umbrella module map, same Info.plist; only the
    # binary differs (simulator dylib).
    mkdir -p "$SIM_FW"
    cp -R "$DEVICE_FW/Headers" "$SIM_FW/Headers"
    cp -R "$DEVICE_FW/Modules" "$SIM_FW/Modules"
    cp "$DEVICE_FW/Info.plist" "$SIM_FW/Info.plist"
    cp "$DYLIB" "$SIM_FW/llama"
    # Mirror the official install name so the app's rpath resolution works
    # identically on both slices.
    OFFICIAL_ID="$(otool -D "$DEVICE_FW/llama" | tail -1 | xargs)"
    install_name_tool -id "$OFFICIAL_ID" "$SIM_FW/llama"
fi

# --- 2b. privacy manifest ------------------------------------------------------
# Every slice needs a complete PrivacyInfo.xcprivacy (App Store Connect
# validation rejects a framework without one). The library is C++
# inference only, so the manifest declares no tracking, no collected
# data, and no required-reason APIs. Copied into the temp/official
# slices here (never into the cached simulator binary's source tree).
for FW in "$DEVICE_FW" "$MACOS_FW" "$SIM_FW"; do
    cp "$REPO/scripts/llama-PrivacyInfo.xcprivacy" "$FW/PrivacyInfo.xcprivacy"
done

# --- 3. combine + verify -------------------------------------------------------
rm -rf "$OUT"
xcodebuild -create-xcframework \
    -framework "$DEVICE_FW" -framework "$SIM_FW" -framework "$MACOS_FW" \
    -output "$OUT" >/dev/null
echo "Assembled: $OUT"
ls "$OUT"
