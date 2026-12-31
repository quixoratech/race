#!/usr/bin/env bash
# Reproducible Godot 4.8 Android debug export. No credentials are stored here.
set -euo pipefail

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
OUT_DIR="$ROOT/build/android"
APK="$OUT_DIR/OVERDRIVE-DRIFT-DISTRICT-debug.apk"
LOG="$OUT_DIR/build.log"
VERIFY_LOG="$OUT_DIR/apk-verification.txt"
mkdir -p "$OUT_DIR"

if ! command -v "$GODOT_BIN" >/dev/null 2>&1 && [[ ! -x "$GODOT_BIN" ]]; then
    echo "Godot executable not found. Set GODOT_BIN to a Godot 4.8-stable binary." >&2
    exit 2
fi
if ! command -v java >/dev/null 2>&1; then
    echo "A JDK is required for Android export (java was not found)." >&2
    exit 2
fi

# Use an existing local debug signing identity. This script deliberately does
# not generate credentials, write passwords, or source a credentials file.
if [[ -z "${GODOT_ANDROID_KEYSTORE_DEBUG_PATH:-}" || \
      -z "${GODOT_ANDROID_KEYSTORE_DEBUG_USER:-}" || \
      -z "${GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD:-}" ]]; then
    echo "Debug signing requires an existing local keystore and all three GODOT_ANDROID_KEYSTORE_DEBUG_PATH, GODOT_ANDROID_KEYSTORE_DEBUG_USER, and GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD values." >&2
    echo "Configure them in your local environment or in Godot Editor Settings; never commit them." >&2
    exit 2
fi

"$GODOT_BIN" --headless --path "$ROOT" --editor --quit >"$LOG" 2>&1
GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$GODOT_ANDROID_KEYSTORE_DEBUG_PATH" \
GODOT_ANDROID_KEYSTORE_DEBUG_USER="$GODOT_ANDROID_KEYSTORE_DEBUG_USER" \
GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="$GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD" \
    "$GODOT_BIN" --headless --path "$ROOT" \
    --export-debug "Android Debug" "$APK" >>"$LOG" 2>&1

if [[ ! -s "$APK" ]]; then
    echo "Export returned without a nonempty APK; see $LOG" >&2
    exit 1
fi

if command -v aapt >/dev/null 2>&1; then
    aapt dump badging "$APK" >"$VERIFY_LOG" 2>&1
    grep -F "package: name='com.overdrive.driftdistrict'" "$VERIFY_LOG" >/dev/null
elif command -v apkanalyzer >/dev/null 2>&1; then
    apkanalyzer manifest print "$APK" >"$VERIFY_LOG" 2>&1
    grep -F 'com.overdrive.driftdistrict' "$VERIFY_LOG" >/dev/null
else
    echo "APK exists, but aapt/apkanalyzer is unavailable; Android package validation was not performed." | tee "$VERIFY_LOG"
fi

echo "APK: $APK"
echo "Build log: $LOG"
echo "Verification log: $VERIFY_LOG"
