# Localization Source Cleanup Plan

## Metadata

- **ID**: T-l10n1
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: localization reviewer, macOS SwiftUI reviewer, QA reviewer
- **Status**: In Progress
- **Date**: 2026-05-18

## Links

- **Analysis**: N/A - Follow-up from adversarial review of PR #3
- **Requirements**: [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-l10n1 design](design.md), [T-g8yte](../T-g8yte-settings-i18n/design.md)
- **Issue**: N/A - No GitHub issue linked
- **PR**: N/A - Local follow-up branch

## Phases

### Phase 1: TDL Setup and Documentation Review

Status: Completed.

1. Completed - Create this TDL task design and plan.
2. Completed - Run localization, SwiftUI, and QA adversarial review of the
   documentation.
3. Completed - Fix accepted documentation findings and repeat review until no
   actionable findings remain.

### Phase 2: Resource Cleanup

Status: Completed.

1. Completed - Add forced Japanese runtime lookup coverage for one simple key
   and one formatted/interpolated key.
2. Completed - Add helper/catalog parity coverage or equivalent drift detection
   for every remaining `LocalizedStringResource.beaconTrace(_:defaultValue:)`
   call site in `Sources/BeaconTrace`, including inline view/chart keys and
   normalized interpolated defaults.
3. Completed - Classify `L10n.string` call sites and migrate low-risk SwiftUI
   labels that already accept `LocalizedStringResource`.
4. Completed - Record the remaining `L10n.string` bridge inventory in this plan,
   grouped by API boundary.
5. Completed - Keep generated `en.lproj/Localizable.strings` and
   `ja.lproj/Localizable.strings` after catalog-only lookup failed validation.
6. Completed - Add generated `.strings` parity coverage against
   `Localizable.xcstrings`.
7. Completed - Preserve `Localizable.xcstrings` and localized `InfoPlist.strings`.
8. Completed - Verify the bundle script still stages localized Info.plist and
   generated Localizable resources.

### Phase 3: Validation and Review Loop

Status: Completed.

1. Completed - Run SwiftPM build and tests with the Xcode toolchain.
2. Completed - Run targeted source resource tree checks.
3. Completed - Run `./script/build_and_run.sh --verify-fixture` and inspect
   `dist/BeaconTrace.app/Contents/Resources/{en,ja}.lproj/InfoPlist.strings`
   and `dist/BeaconTrace.app/Contents/Resources/{en,ja}.lproj/Localizable.strings`
   exist.
4. Completed - Run `./script/verify_localization_resources.sh` to regression-check
   top-level and SwiftPM-bundle localized resources in `dist/BeaconTrace.app`.
5. Completed - Run adversarial implementation review.
6. Completed - Fix accepted findings and repeat review until no actionable
   findings remain.

### Phase 4: Commit and Push

Status: Pending.

1. Pending - Stage the coherent L10n/resource cleanup slice.
2. Pending - Generate a `gcm`-style commit message from staged changes.
3. Pending - Commit and push the branch.

## Acceptance Criteria

- `Localizable.xcstrings` is the only editable UI translation catalog.
- Retained Swift helper keys/defaults and inline `.beaconTrace` call sites are
  treated as an access layer and covered by parity checks against the catalog,
  including normalized interpolated defaults.
- Remaining `L10n.string` bridge usage is inventoried by API boundary.
- `en.lproj/InfoPlist.strings` and `ja.lproj/InfoPlist.strings` remain present.
- Generated `en.lproj/Localizable.strings` and `ja.lproj/Localizable.strings`
  remain present and exactly match the catalog.
- The built app bundle contains localized `InfoPlist.strings` files under
  `Contents/Resources/{en,ja}.lproj/`.
- The built app bundle contains generated `Localizable.strings` files under
  `Contents/Resources/{en,ja}.lproj/`.
- The built app bundle passes `./script/verify_localization_resources.sh`.
- SwiftUI and accessibility formatting tests still pass.
- Tests prove Japanese runtime lookup for at least one simple UI key and one
  formatted/interpolated generated `.strings` key.
- The app code still resolves localized strings through `Bundle.module`.
- Reviewers find no remaining actionable blocker or high-value correction for
  this slice.

## Remaining `L10n.string` Bridge Inventory

- Formatted/interpolated helpers: `locationStatus`, toolbar/settings interval
  labels, band-empty messages, network aliases, privacy accessibility strings,
  channel labels, percent values, dBm values, and scan error descriptions need
  `String` output because they compose runtime values.
- Swift Charts labels and values: chart axes, mark dimensions, and accessibility
  values take plain `String` labels at the current call sites.
- Accessibility/help APIs: help text, accessibility labels, and accessibility
  values often consume `StringProtocol`/plain `String` after runtime composition.
- Table and control titles: `TableColumn`, `Button`, `Toggle`, `Tab`, and
  navigation title call sites that currently use `L10n.string` remain as bridge
  users unless a compile-verified initializer accepts `LocalizedStringResource`.
- Model/store state strings: privacy display labels and scan state messages are
  stored or passed through non-View data models as plain strings.
- Low-risk direct resource migrations in this slice: the static privacy-mode
  `Label` text in `ContentView` and `ScanToolbarView` now uses `Text(.key)`.

## Validation Log

- 2026-05-18 - Created follow-up TDL task for localization source cleanup before
  making resource edits.
- 2026-05-18 - First adversarial documentation review found missing proof for
  catalog-only runtime lookup, built-bundle InfoPlist staging, helper/catalog
  drift detection, and `L10n.string` call-site classification. Updated the
  design and plan to require those checks before implementation closure.
- 2026-05-18 - Second adversarial documentation review narrowed the remaining
  gaps to inline `.beaconTrace` drift coverage, explicit bridge inventory, and
  recursive built-bundle `Localizable.strings` absence checks. Updated the plan
  to cover those cases.
- 2026-05-18 - Implementation validation showed catalog-only lookup is not safe
  in the current SwiftPM runtime: after deleting source `Localizable.strings`,
  forced Japanese lookup returned English defaults. Reframed this task to keep
  `Localizable.strings` as generated runtime artifacts and added catalog parity
  tests so they cannot drift silently.
- 2026-05-18 - Added runtime Japanese resource lookup coverage, Swift
  `.beaconTrace` key/default parity coverage, generated `.strings` parity
  coverage, and a remaining bridge inventory. Xcode toolchain `swift test`
  passed with 58 Swift Testing tests.
- 2026-05-18 - First implementation review found gaps in interpolated default
  parity, required-locale checks, and regression protection for app-bundle
  localization staging. Fixed parity normalization, required locale assertions,
  and added `script/verify_localization_resources.sh` as a release gate for
  staged localized resources.
- 2026-05-18 - Final adversarial implementation review found no actionable
  findings. `./script/verify_localization_resources.sh` passed and Xcode
  toolchain `swift test` passed with 58 Swift Testing tests. Plain
  CommandLineTools `swift test` remains unsuitable because the `Testing` module
  is unavailable there.

## External References

- N/A - Derived from existing task T-g8yte and current repository resources.
