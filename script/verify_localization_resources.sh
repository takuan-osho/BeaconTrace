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
  "$MODULE_RESOURCES_DIR/en.lproj/Localizable.strings"
  "$MODULE_RESOURCES_DIR/ja.lproj/Localizable.strings"
)

for file in "${required_files[@]}"; do
  if [[ ! -f "$file" ]]; then
    echo "missing localized resource: $file" >&2
    exit 1
  fi
  plutil -lint "$file" >/dev/null
done

require_strings_key() {
  local file="$1"
  local key="$2"

  local value
  if ! value="$(plutil -extract "$key" raw "$file" 2>/dev/null)" || [[ -z "$value" ]]; then
    echo "missing or empty localized key '$key' in: $file" >&2
    exit 1
  fi
}

for locale in en ja; do
  info_strings="$RESOURCES_DIR/$locale.lproj/InfoPlist.strings"
  localizable_strings="$MODULE_RESOURCES_DIR/$locale.lproj/Localizable.strings"

  require_strings_key "$info_strings" "NSLocationUsageDescription"
  require_strings_key "$info_strings" "NSLocationWhenInUseUsageDescription"
  require_strings_key "$localizable_strings" "scan"
  require_strings_key "$localizable_strings" "permissionRequired"
  require_strings_key "$localizable_strings" "privacyMode"
  require_strings_key "$localizable_strings" "exportCSV"
done
