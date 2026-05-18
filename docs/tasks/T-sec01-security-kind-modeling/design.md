# Security Kind Modeling

## Metadata

- **ID**: T-sec01
- **Type**: Task Design
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: domain modeling reviewer, macOS SwiftUI/i18n reviewer, QA reviewer
- **Status**: In Progress
- **Date**: 2026-05-19

## Links

- **Analysis**: N/A - Follow-up from adversarial review of PR #3
- **Requirements**: [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-sec01 plan](plan.md)
- **Issue**: N/A - No GitHub issue linked
- **PR**: N/A - Local follow-up branch

## Objective

Make Wi-Fi security type a typed domain value instead of a UI-facing string so
filtering, picker options, row models, and localization dispatch cannot break
when an English display label changes.

## Problem Statement

`SecurityInfo` currently stores `displayName: String`, and app code treats that
string as both a display label and a semantic identifier. The most fragile path
is `L10n.securityDisplayName(_ displayName: String)`, which switches on English
strings such as `WPA2-Personal` and falls back to the input when it does not
recognize a value. A Core-side spelling change would silently bypass Japanese
localization.

The string identity also leaks into `FilterState.selectedSecurity`,
`ScanStore.securityOptions`, and `SignalRowModel.security`. That makes the
security filter and table display depend on the same mutable presentation text
used for CSV/export compatibility.

## Proposed Design

Introduce a `SecurityKind` enum in `Sources/BeaconTraceCore/Models/SecurityInfo.swift`.
It should be `Equatable`, `Hashable`, and `Sendable`, with one case for each
security family the parser currently emits:

- `open`
- `wpaPersonal`
- `wpaWpa2Personal`
- `wpa2Personal`
- `wpa3Personal`
- `wpa2Wpa3Personal`
- `wpa2Enterprise`
- `owe`
- `unknown`
- `legacy(String)`

`SecurityInfo` should store `kind: SecurityKind` as its semantic value.
`displayName` should remain as a computed compatibility property derived from
`kind` so CSV export, diagnostics, and older fixtures continue to receive
human-readable strings. Keep a compatibility initializer that accepts
`displayName: String`. It must map known legacy strings to first-class enum
cases and preserve unknown legacy strings as `.legacy(displayName)`, not collapse
them to `.unknown`. New production code should initialize with first-class
`kind` cases, and parser-generated values must not use `.legacy`.

`SecurityKind` must provide a canonical `sortRank` and `displaySortValue`.
Picker options and table sort keys must use this order:

1. `.open`
2. `.owe`
3. `.wpaPersonal`
4. `.wpaWpa2Personal`
5. `.wpa2Personal`
6. `.wpa2Wpa3Personal`
7. `.wpa3Personal`
8. `.wpa2Enterprise`
9. `.unknown`
10. `.legacy(String)`

Known first-class cases sort by `sortRank`. `.legacy(String)` sorts after every
known case, first by localized-standard comparison of the preserved legacy
display string, then by exact string comparison when localized comparison
returns `.orderedSame` for distinct strings. Ordering must not depend on `Set`
iteration, source scan order, localized copy, or enum declaration as an
accidental side effect.

Update the parser to return `SecurityInfo(kind: ...)` and rename the private
classification helper from display-name generation to security-kind
classification. Malformed RSN/security contents and unrecognized security suite
combinations should continue to map to `.unknown`. Well-formed information
element data that contains no WPA vendor IE and no RSN IE should continue to map
to `.open`; non-security IE-only data must not become `.unknown`.

Move app semantics off strings:

- `FilterState.selectedSecurity` becomes `SecurityKind?`.
- `ScanStore.securityOptions` returns `[SecurityKind]`.
- `SignalRowModel.security` becomes `SecurityKind`.
- `SignalRowModel` exposes a separate comparable `securitySortValue`.
- `NetworkTableView` localizes from `SecurityKind` and uses
  `securitySortValue` for the `TableColumn` value/sort key.
- `SidebarView` tags security filter picker rows with `SecurityKind?`.
- `L10n.securityDisplayName(_:)` switches exhaustively on `SecurityKind`, not
  English strings. The switch must not use a `default` branch for first-class
  cases; `.legacy` may return the preserved display string as an explicit
  compatibility fallback.

CSV export may continue to use `network.security.displayName` because exported
CSV is an external human-readable artifact and this task does not change export
schema or localization behavior.

## Non-Goals

- Do not introduce third-party code generation or localization tooling.
- Do not redesign RSN/WPA parsing beyond replacing the final classification
  output type.
- Do not change CSV column names or localize CSV security values.
- Do not remove the `displayName` compatibility initializer in this slice unless
  all tests and fixtures can be migrated with no extra churn.
- Do not update historical requirements or ADR examples unless they block
  current implementation review; this task document records the current
  follow-up design.

## Test Design

Validation must prove both behavior preservation and removal of fragile string
identity from active app paths:

- Parser tests assert `SecurityInfo.kind` for open, WPA, WPA2, WPA3, OWE,
  enterprise, malformed, and unknown inputs.
- Parser tests include a well-formed non-WPA/non-RSN IE fixture and assert it
  remains `.open`.
- Parser tests include mixed WPA vendor IE plus RSN PSK data and assert
  `.wpaWpa2Personal`.
- Compatibility tests prove known legacy display names map to the expected
  `SecurityKind` and still produce the same computed `displayName`.
- Compatibility tests prove unknown legacy display names are preserved as
  `.legacy(...)` and still round-trip through `displayName`.
- Filter tests use `SecurityKind` selection and prove selected security matches
  by enum, not string spelling.
- Store/view-model tests assert security options and `SignalRowModel.security`
  are typed values, and security options follow the documented stable order.
- Table/view-model tests assert `SignalRowModel.securitySortValue` preserves a
  comparable sort key for the Security column, including the exact-string final
  tie-breaker for legacy values.
- Localization tests cover every first-class `SecurityKind` case, including
  `.unknown`, and verify `L10n.securityDisplayName(_:)` accepts typed values.
- CSV tests assert the Security column still contains the preserved English
  `displayName` for migrated typed kinds.
- Full SwiftPM tests pass with the Xcode toolchain.

## Review Design

Run adversarial reviews after documentation and implementation:

- Domain modeling reviewer: checks enum cases, compatibility boundaries, and
  whether string identity remains in core filtering or row models.
- macOS SwiftUI/i18n reviewer: checks picker/table binding types and localized
  security display behavior.
- QA reviewer: checks parser, filter, compatibility, and regression coverage.

Accepted findings must be fixed and reviewed again until no reviewer identifies
an actionable blocker or high-value correction for this slice.

## Commit Traceability

Implementation commits for this task should reference:

- `Implements: FR-5nsmh`
- `Related ADR: ADR-ifyc8`
- `Task: T-sec01`

## External References

- N/A - Based on current repository architecture and parser behavior.
