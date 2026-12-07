#!/bin/bash
# Builds build/AgentAwake.app and dist/AgentAwake.zip. Needs Xcode Command Line Tools.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${VERSION:-1.0.0}"
APP=build/AgentAwake.app
rm -rf build dist && mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" dist

# Universal binary (Apple Silicon + Intel). -target is required: without it the
# min macOS can be set too high and Finder refuses to open the app.
swiftc -O -parse-as-library -target arm64-apple-macos13  Sources/main.swift -o build/arm64
swiftc -O -parse-as-library -target x86_64-apple-macos13 Sources/main.swift -o build/x86_64
lipo -create build/arm64 build/x86_64 -output "$APP/Contents/MacOS/AgentAwake"
rm build/arm64 build/x86_64

# Icon
ICONSET=build/AppIcon.iconset && mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s Resources/icon_1024.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) Resources/icon_1024.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns" && rm -rf "$ICONSET"

sed "s/__VERSION__/$VERSION/g" Resources/Info.plist > "$APP/Contents/Info.plist"
codesign --force --deep -s - "$APP"
ditto -c -k --keepParent "$APP" dist/AgentAwake.zip
echo "Built $APP and dist/AgentAwake.zip (v$VERSION)"
