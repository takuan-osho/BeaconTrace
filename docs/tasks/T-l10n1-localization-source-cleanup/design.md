# Localization Source Cleanup

## Metadata

- **ID**: T-l10n1
- **Type**: Task Design
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: localization reviewer, macOS SwiftUI reviewer, QA reviewer
- **Status**: In Progress
- **Date**: 2026-05-18

## Links

- **Analysis**: N/A - Follow-up from adversarial review of PR #3
- **Requirements**: [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-l10n1 plan](plan.md), [T-g8yte](../T-g8yte-settings-i18n/design.md)
- **Issue**: N/A - No GitHub issue linked
- **PR**: N/A - Local follow-up branch

## Objective

Reduce BeaconTrace localization drift by making `Localizable.xcstrings` the
single editable translation catalog for app UI strings while preserving the
generated `.strings` runtime artifacts and localized `InfoPlist.strings` files
needed by the SwiftPM and hand-built macOS app bundle workflows.

## Problem Statement

The settings/i18n slice introduced three places that can appear to define the
same localized UI strings:

- `Sources/BeaconTrace/Resources/Localizable.xcstrings`
- `Sources/BeaconTrace/Resources/*/Localizable.strings`
- `LocalizedStringResource+BeaconTrace.swift`

The `.strings` copies duplicate the string catalog content and must be kept in
sync. They currently describe themselves as generated runtime lookup files, and
implementation validation proved that deleting them makes explicit Japanese
runtime lookup fall back to English defaults in the current SwiftPM toolchain.
This task therefore keeps them as generated artifacts instead of deleting them.

The Swift helper declares keys and English default values. It remains useful as
an access layer for typed keys and formatted strings, but it can also drift from
the catalog if maintainers edit copy in Swift without updating
`Localizable.xcstrings`. This task must either migrate low-risk SwiftUI labels
to direct catalog-backed resources or add parity coverage that catches key and
default drift for every remaining
`LocalizedStringResource.beaconTrace(_:defaultValue:)` call site in
`Sources/BeaconTrace`, including inline chart and accessibility labels.

## Proposed Design

Keep `en.lproj/Localizable.strings` and `ja.lproj/Localizable.strings` as
generated SwiftPM runtime lookup artifacts. Add tests that fail when either
generated file drifts from `Localizable.xcstrings`. Keep
`en.lproj/InfoPlist.strings` and `ja.lproj/InfoPlist.strings` because the app
bundle script stages localized Info.plist usage descriptions from those
resources.

Continue to use `LocalizedStringResource.beaconTrace(_:defaultValue:)` so calls
resolve through `Bundle.module`. Treat `LocalizedStringResource+BeaconTrace.swift`
as a derived/access layer, not a translation source. For APIs that require a
`String`, keep the small `L10n.string(_:)` bridge. For current SwiftUI call
sites that already accept `LocalizedStringResource` and can be migrated without
behavioral risk, pass resources directly. Document remaining bridge call sites
by API boundary instead of leaving the exception implicit. The inventory should
separate formatted helper functions, Swift Charts labels/values, accessibility
or help text APIs, model/state strings, and SwiftUI APIs that still need
`String`.

The bundle script should keep copying `.lproj` directories from the SwiftPM
resource bundle because they contain `InfoPlist.strings` and generated
`Localizable.strings` runtime lookup artifacts.

## Test Design

Validation must prove that generated `.strings` files are runtime artifacts
derived from the catalog and not independent editable translation sources:

- XcodeBuildMCP SwiftPM build succeeds.
- XcodeBuildMCP SwiftPM tests succeed, especially localization formatting tests.
- Tests force Japanese lookup through the app resource bundle for at least one
  simple UI key and one formatted/interpolated key. These tests must fail if the
  runtime falls back to English `defaultValue` strings.
- Tests or scripts check key/default parity, including normalized interpolated
  defaults, between all remaining
  `LocalizedStringResource.beaconTrace(_:defaultValue:)` call sites and the
  string catalog.
- Tests check generated `en.lproj/Localizable.strings` and
  `ja.lproj/Localizable.strings` exactly match `Localizable.xcstrings`.
- The resource tree still has `Localizable.xcstrings`, generated
  `*/Localizable.strings`, and `*/InfoPlist.strings`.
- The hand-built `dist/BeaconTrace.app` still contains
  `Contents/Resources/{en,ja}.lproj/InfoPlist.strings` and generated
  `Contents/Resources/{en,ja}.lproj/Localizable.strings` for runtime lookup.
  The SwiftPM resource bundle inside the app must also retain its localized
  `InfoPlist.strings`, `Localizable.strings`, and `Localizable.xcstrings`.

## Review Design

Run adversarial reviews after the documentation and implementation:

- Localization reviewer: checks that there is one editable translation catalog,
  generated `.strings` parity, and no accidental removal of Info.plist
  localization.
- macOS SwiftUI reviewer: checks that the retained `L10n.string` bridge is
  scoped to APIs requiring `String` and does not require a risky broad rewrite.
- QA reviewer: checks that validation is sufficient and localization tests cover
  formatted/interpolated strings.

Accepted findings must be fixed and reviewed again until no reviewer identifies
an actionable blocker or high-value correction for this slice.

## Commit Traceability

Implementation commits for this task should reference:

- `Implements: FR-5nsmh`
- `Related ADR: ADR-ifyc8`
- `Task: T-l10n1`

## External References

- N/A - Based on existing SwiftPM resource behavior in this repository.
