#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_BUNDLE="${1:-$ROOT_DIR/dist/BeaconTrace.app}"
RESOURCES_DIR="$APP_BUNDLE/Contents/Resources"

if [[ -d "$RESOURCES_DIR/BeaconTrace_BeaconTraceFeature.bundle" ]]; then
  MODULE_BUNDLE="$RESOURCES_DIR/BeaconTrace_BeaconTraceFeature.bundle"
else
  MODULE_BUNDLE="$RESOURCES_DIR/BeaconTrace_BeaconTrace.bundle"
fi

if [[ -d "$MODULE_BUNDLE/Contents/Resources" ]]; then
  MODULE_RESOURCES_DIR="$MODULE_BUNDLE/Contents/Resources"
else
  MODULE_RESOURCES_DIR="$MODULE_BUNDLE"
fi

if [[ ! -d "$RESOURCES_DIR" ]]; then
  echo "missing app resources directory: $RESOURCES_DIR" >&2
  exit 1
fi

required_files=(
  "$RESOURCES_DIR/en.lproj/InfoPlist.strings"
  "$RESOURCES_DIR/ja.lproj/InfoPlist.strings"
  "$MODULE_RESOURCES_DIR/en.lproj/InfoPlist.strings"
  "$MODULE_RESOURCES_DIR/ja.lproj/InfoPlist.strings"
  "$MODULE_RESOURCES_DIR/en.lproj/Localizable.strings"
  "$MODULE_RESOURCES_DIR/ja.lproj/Localizable.strings"
)

for file in "${required_files[@]}"; do
  if [[ ! -f "$file" ]]; then
    echo "missing localized resource: $file" >&2
    exit 1
  fi
done
