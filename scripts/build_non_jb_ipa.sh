#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "\${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="\${1:-$ROOT/nonjb-artifacts}"
mkdir -p "$OUT_DIR"

if [[ -z "\${THEOS:-}" || ! -d "$THEOS" ]]; then
  echo "THEOS must point to a prepared Theos checkout." >&2
  exit 2
fi

SDK_PATH="$(find "$THEOS/sdks" -maxdepth 1 -type d -name 'iPhoneOS*.sdk' | sort -V | tail -n 1)"
if [[ -z "$SDK_PATH" || ! -d "$SDK_PATH" ]]; then
  echo "No iPhoneOS SDK found under $THEOS/sdks." >&2
  exit 2
fi

echo "Building containing app with SDK: $SDK_PATH"
make -C "$ROOT/DemoHost" clean package FINALPACKAGE=1

IPA_PATH="$(find "$ROOT/DemoHost/packages" -maxdepth 1 -type f -name '*.ipa' -print -quit)"
if [[ -z "$IPA_PATH" ]]; then
  echo "Theos did not produce a DemoHost IPA." >&2
  exit 3
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT
unzip -q "$IPA_PATH" -d "$WORK_DIR"
APP_PATH="$WORK_DIR/Payload/KGTDemoHost.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "Expected app bundle is missing: $APP_PATH" >&2
  exit 4
fi

PLUGINS_DIR="$APP_PATH/PlugIns"
APPEX_PATH="$PLUGINS_DIR/KyoBroadcastExtension.appex"
mkdir -p "$APPEX_PATH"
cp "$ROOT/NonJailbreak/BroadcastExtension/Info.plist" "$APPEX_PATH/Info.plist"

xcrun --sdk iphoneos clang \
  -arch arm64 \
  -isysroot "$SDK_PATH" \
  -miphoneos-version-min=14.0 \
  -fobjc-arc -fmodules -fapplication-extension \
  -Wall -Wextra -Wno-deprecated-declarations \
  -bundle -undefined dynamic_lookup \
  -I"$ROOT/NonJailbreak/Shared" \
  "$ROOT/NonJailbreak/BroadcastExtension/KGTBroadcastSampleHandler.m" \
  -framework Foundation \
  -framework UIKit \
  -framework ReplayKit \
  -framework Vision \
  -framework CoreMedia \
  -framework CoreVideo \
  -framework CoreFoundation \
  -framework QuartzCore \
  -o "$APPEX_PATH/KyoBroadcastExtension"

plutil -lint "$APPEX_PATH/Info.plist"
plutil -lint "$ROOT/NonJailbreak/KyoBroadcastExtension.entitlements"
plutil -lint "$ROOT/NonJailbreak/KyoDemoHost.entitlements"

# Ad-hoc signatures are for CI structure verification only. The device build
# must be re-signed with a profile that grants this App Group to BOTH targets.
codesign --force --sign - --timestamp=none \
  --entitlements "$ROOT/NonJailbreak/KyoBroadcastExtension.entitlements" \
  "$APPEX_PATH"
codesign --force --sign - --timestamp=none \
  --entitlements "$ROOT/NonJailbreak/KyoDemoHost.entitlements" \
  "$APP_PATH"

codesign --verify --deep --strict "$APP_PATH"
test -f "$APP_PATH/KGTDemoHost"
test -f "$APPEX_PATH/KyoBroadcastExtension"
file "$APP_PATH/KGTDemoHost"
file "$APPEX_PATH/KyoBroadcastExtension"

mkdir -p "$OUT_DIR"
rm -f "$OUT_DIR/Kyo-Game-Translator-NonJB.ipa"
(cd "$WORK_DIR" && /usr/bin/zip -qry "$OUT_DIR/Kyo-Game-Translator-NonJB.ipa" Payload)
unzip -l "$OUT_DIR/Kyo-Game-Translator-NonJB.ipa" | grep -q 'PlugIns/KyoBroadcastExtension.appex/KyoBroadcastExtension'

echo "Non-JB IPA packaged: $OUT_DIR/Kyo-Game-Translator-NonJB.ipa"
