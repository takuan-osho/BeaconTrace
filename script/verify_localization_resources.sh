#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RESOURCES_DIR="$ROOT_DIR/dist/BeaconTrace.app/Contents/Resources"
MODULE_RESOURCES_DIR="$RESOURCES_DIR/BeaconTrace_BeaconTrace.bundle"

if [[ ! -d "$RESOURCES_DIR" ]]; then
  echo "missing app resources directory: $RESOURCES_DIR" >&2
  exit 1
fi

required_files=(
  "$RESOURCES_DIR/en.lproj/InfoPlist.strings"
  "$RESOURCES_DIR/ja.lproj/InfoPlist.strings"
  "$RESOURCES_DIR/en.lproj/Localizable.strings"
  "$RESOURCES_DIR/ja.lproj/Localizable.strings"
  "$MODULE_RESOURCES_DIR/en.lproj/InfoPlist.strings"
  "$MODULE_RESOURCES_DIR/ja.lproj/InfoPlist.strings"
  "$MODULE_RESOURCES_DIR/en.lproj/Localizable.strings"
  "$MODULE_RESOURCES_DIR/ja.lproj/Localizable.strings"
  "$MODULE_RESOURCES_DIR/Localizable.xcstrings"
)

for file in "${required_files[@]}"; do
  if [[ ! -f "$file" ]]; then
    echo "missing localized resource: $file" >&2
    exit 1
  fi
done
