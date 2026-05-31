#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-run}"
APP_NAME="BeaconTrace"
SWIFTPM_EXECUTABLE_NAME="BeaconTraceSwiftPM"
BUNDLE_ID="com.takuan-osho.BeaconTrace"
MIN_SYSTEM_VERSION="15.0"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"
APP_CONTENTS="$APP_BUNDLE/Contents"
APP_MACOS="$APP_CONTENTS/MacOS"
APP_RESOURCES="$APP_CONTENTS/Resources"
APP_BINARY="$APP_MACOS/$APP_NAME"
INFO_PLIST="$APP_CONTENTS/Info.plist"

cd "$ROOT_DIR"

if [[ -d /Applications/Xcode.app/Contents/Developer ]]; then
  export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
fi

pkill -x "$APP_NAME" >/dev/null 2>&1 || true

swift build
BUILD_DIR="$(swift build --show-bin-path)"
BUILD_BINARY="$BUILD_DIR/$SWIFTPM_EXECUTABLE_NAME"
RESOURCE_BUNDLE="$BUILD_DIR/${APP_NAME}_${APP_NAME}Feature.bundle"
APP_INFO_STRINGS_DIR="$ROOT_DIR/BeaconTraceApp"

rm -rf "$APP_BUNDLE"
mkdir -p "$APP_MACOS" "$APP_RESOURCES"
cp "$BUILD_BINARY" "$APP_BINARY"
chmod +x "$APP_BINARY"

if [[ -d "$RESOURCE_BUNDLE" ]]; then
  cp -R "$RESOURCE_BUNDLE" "$APP_RESOURCES/"
else
  echo "missing feature resource bundle: $RESOURCE_BUNDLE" >&2
  exit 1
fi

find "$APP_INFO_STRINGS_DIR" -maxdepth 1 -name "*.lproj" -type d -exec cp -R {} "$APP_RESOURCES/" \;

cat >"$INFO_PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>$APP_NAME</string>
  <key>CFBundleIdentifier</key>
  <string>$BUNDLE_ID</string>
  <key>CFBundleName</key>
  <string>$APP_NAME</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>LSMinimumSystemVersion</key>
  <string>$MIN_SYSTEM_VERSION</string>
  <key>NSLocationUsageDescription</key>
  <string>BeaconTrace uses Location Services only to let macOS return nearby Wi-Fi network names and access point identifiers. Scan results stay on this Mac unless you export them.</string>
  <key>NSLocationWhenInUseUsageDescription</key>
  <string>BeaconTrace uses Location Services only to let macOS return nearby Wi-Fi network names and access point identifiers. Scan results stay on this Mac unless you export them.</string>
  <key>NSPrincipalClass</key>
  <string>NSApplication</string>
</dict>
</plist>
PLIST

open_app() {
  rm -f "$APP_RESOURCES/fixture-mode"
  rm -f /tmp/beacontrace-fixture-mode
  /usr/bin/open -n "$APP_BUNDLE"
}

run_fixture_app() {
  rm -f /tmp/beacontrace-fixture-mode
  mkdir -p "$APP_RESOURCES"
  : > "$APP_RESOURCES/fixture-mode"
  test -f "$APP_RESOURCES/fixture-mode"
  /usr/bin/open -n "$APP_BUNDLE"
}

run_denied_app() {
  rm -f "$APP_RESOURCES/fixture-mode"
  rm -f /tmp/beacontrace-fixture-mode
  /usr/bin/open -n "$APP_BUNDLE" --args --simulate-location-denied
}

case "$MODE" in
  run)
    open_app
    ;;
  --debug|debug)
    lldb -- "$APP_BINARY"
    ;;
  --logs|logs)
    open_app
    /usr/bin/log stream --info --style compact --predicate "process == \"$APP_NAME\""
    ;;
  --telemetry|telemetry)
    open_app
    /usr/bin/log stream --info --style compact --predicate "subsystem == \"$BUNDLE_ID\""
    ;;
  --verify|verify)
    open_app
    sleep 2
    pgrep -x "$APP_NAME" >/dev/null
    ;;
  --fixture|fixture)
    run_fixture_app
    ;;
  --verify-fixture|verify-fixture)
    run_fixture_app
    sleep 2
    pgrep -x "$APP_NAME" >/dev/null
    ;;
  --simulate-location-denied|simulate-location-denied)
    run_denied_app
    ;;
  --verify-location-denied|verify-location-denied)
    run_denied_app
    sleep 2
    pgrep -x "$APP_NAME" >/dev/null
    ;;
  *)
    echo "usage: $0 [run|--debug|--logs|--telemetry|--verify|--fixture|--verify-fixture|--simulate-location-denied|--verify-location-denied]" >&2
    exit 2
    ;;
esac
