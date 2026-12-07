#!/usr/bin/env bash
# Builds build/Coffee.app (ad-hoc signed). Pass `install` to also copy it to /Applications.
# Optional env var SWIFTPM_FLAGS is appended to the swift build invocations
# (e.g. SWIFTPM_FLAGS=--disable-sandbox scripts/build-app.sh).
set -euo pipefail

if [[ $# -gt 1 || ( -n "${1:-}" && "${1:-}" != "install" ) ]]; then
    echo "usage: scripts/build-app.sh [install]" >&2
    exit 2
fi

cd "$(dirname "$0")/.."

read -ra FLAGS <<< "${SWIFTPM_FLAGS:-}"

swift build -c release ${FLAGS[@]+"${FLAGS[@]}"}
BIN_PATH="$(swift build -c release --show-bin-path ${FLAGS[@]+"${FLAGS[@]}"})"

APP=build/Coffee.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_PATH/Coffee" "$APP/Contents/MacOS/Coffee"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

codesign --force --sign - "$APP"
codesign --verify "$APP"

if [[ "${1:-}" == "install" ]]; then
    rm -rf /Applications/.Coffee.app.new
    cp -R "$APP" /Applications/.Coffee.app.new
    # Only stop the running app once the new copy is safely staged.
    pkill -x Coffee || true
    rm -rf /Applications/Coffee.app
    mv /Applications/.Coffee.app.new /Applications/Coffee.app
    echo "Installed /Applications/Coffee.app"
fi

echo "Built $APP"
