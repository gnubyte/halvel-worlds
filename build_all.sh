#!/bin/bash
# Build all release artifacts for The Lost Kingdom.
# macOS export ships a universal binary (4.7 templates only embed universal);
# this script thins it to arm64 for Apple silicon, per release requirements.
set -e
cd "$(dirname "$0")"
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
APP_NAME="The Lost Kingdom- Shadows of Eldoria"

rm -rf build
mkdir -p build/web

"$GODOT" --headless --path . --export-release "Windows Desktop" build/TheLostKingdom_win64.exe
"$GODOT" --headless --path . --export-release "Linux" build/TheLostKingdom_linux.x86_64
"$GODOT" --headless --path . --export-release "Web" build/web/index.html
"$GODOT" --headless --path . --export-release "macOS" build/_macos_universal.zip

# thin to arm64
WORK=$(mktemp -d)
unzip -q build/_macos_universal.zip -d "$WORK"
BIN="$WORK/$APP_NAME.app/Contents/MacOS/$APP_NAME"
lipo -thin arm64 "$BIN" -output "$BIN.arm64" && mv "$BIN.arm64" "$BIN"
(
  cd "$WORK"
  zip -qr "$OLDPWD/build/TheLostKingdom_macOS_arm64.zip" "$APP_NAME.app"
)
rm -rf "$WORK" build/_macos_universal.zip

# zip the rest
cp build/TheLostKingdom_win64.exe /tmp/ 2>/dev/null || true
(
  cd build
  zip -q TheLostKingdom_win64.zip TheLostKingdom_win64.exe
  zip -q TheLostKingdom_linux.zip TheLostKingdom_linux.x86_64
  (cd web && zip -qr ../TheLostKingdom_web.zip .)
  rm TheLostKingdom_win64.exe TheLostKingdom_linux.x86_64
)
rm -rf build/web
echo "---- artifacts:"
ls -la build/
