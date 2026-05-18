# Security Kind Modeling Plan

## Metadata

- **ID**: T-sec01
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: domain modeling reviewer, macOS SwiftUI/i18n reviewer, QA reviewer
- **Status**: In Progress
- **Date**: 2026-05-19

## Links

- **Analysis**: N/A - Follow-up from adversarial review of PR #3
- **Requirements**: [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-sec01 design](design.md)
- **Issue**: N/A - No GitHub issue linked
- **PR**: N/A - Local follow-up branch

## Phases

### Phase 1: TDL Setup and Documentation Review

Status: Completed.

1. Completed - Create this TDL task design and plan.
2. Completed - Run domain modeling, SwiftUI/i18n, and QA adversarial review of
   the documentation.
3. Completed - Fix accepted documentation findings and repeat review until no
   actionable findings remain.

### Phase 2: Domain Model Migration

Status: Completed.

1. Completed - Add `SecurityKind` and make `SecurityInfo.kind` the stored
   semantic value.
2. Completed - Keep computed `SecurityInfo.displayName` and a legacy display-name
   initializer for fixture/export compatibility, preserving unknown legacy
   display names as `.legacy(...)`.
3. Completed - Update `InformationElementParser` to classify into
   `SecurityKind` while preserving non-security IE-only data as `.open`.
4. Completed - Update `FilterState`, `ScanStore.securityOptions`, and
   `SignalRowModel` to use `SecurityKind` instead of `String`.
5. Completed - Add an explicit stable sort contract for security options and a
   `SignalRowModel.securitySortValue` for the table Security column.
6. Completed - Update SwiftUI picker/table call sites to localize from
   `SecurityKind`.
7. Completed - Update tests and fixtures to assert or pass typed security values
   where that clarifies semantics.

### Phase 3: Validation and Review Loop

Status: Completed.

1. Completed - Run SwiftPM tests with the Xcode toolchain.
2. Completed - Skip the fixture build script because this slice does not touch
   app packaging or resource staging paths.
3. Completed - Run adversarial implementation review.
4. Completed - Fix accepted findings and repeat review until no actionable
   findings remain.

### Phase 4: Commit and Push

Status: Completed.

1. Completed - Stage the coherent SecurityInfo enum modeling slice.
2. Completed - Generate a `gcm`-style commit message from staged changes.
3. Completed - Commit and push the branch.

## Acceptance Criteria

- `SecurityInfo` stores a typed `SecurityKind` semantic value.
- Active parser, filter, store, row-model, picker, table, and localization paths
  do not use English security display names as semantic identifiers.
- Existing human-readable security display names are preserved through computed
  `displayName`.
- Unknown legacy display-name initializer input is preserved as `.legacy(...)`
  instead of silently normalizing to `.unknown`.
- Security picker options and Security table sorting use documented stable sort
  values: known cases by explicit `sortRank`, then `.legacy(String)` by
  preserved display string with an exact-string final tie-breaker.
- CSV export output remains unchanged for security values.
- Parser and filter tests cover typed security matching.
- Parser tests preserve non-security IE-only `.open` behavior and mixed
  WPA/WPA2 `.wpaWpa2Personal` behavior.
- Compatibility coverage exists for known legacy display names.
- Compatibility coverage exists for unknown legacy display names.
- Localization coverage exists for every first-class `SecurityKind` case.
- CSV coverage asserts Security column values for typed security kinds.
- Full SwiftPM tests pass with the Xcode toolchain.
- Reviewers find no remaining actionable blocker or high-value correction for
  this slice.

## Validation Log

- 2026-05-19 - Created follow-up TDL task for SecurityInfo enum modeling before
  making domain-model edits.
- 2026-05-19 - First adversarial documentation review found missing contracts
  for unknown legacy display names, security picker/table ordering, parser
  preservation of non-security IE-only Open classification, mixed WPA/WPA2
  parser coverage, full security localization coverage, and CSV security value
  regression coverage. Updated the design and plan to require those behaviors
  and tests before implementation closure.
- 2026-05-19 - Second and third documentation review passes narrowed the only
  remaining issue to sort-order determinism. Updated the canonical ordering to
  require explicit rank for known cases and an exact-string final tie-breaker
  for legacy values.
- 2026-05-19 - Implemented `SecurityKind`, moved parser/filter/store/row-model
  and SwiftUI security display paths off English string identity, added parser
  preservation tests, compatibility tests, security option ordering tests, CSV
  security value tests, and typed localization coverage. Xcode toolchain
  `swift test` passed with 70 Swift Testing tests.
- 2026-05-19 - First implementation review found table sort value divergence
  from the canonical `SecurityKind` order for natural legacy names and one
  production fixture still using the legacy display-name initializer. Made
  `SecurityKind` `Comparable`, changed `SignalRowModel.securitySortValue` to a
  typed comparable value, updated the app fixture to `kind: .wpa2Personal`, and
  added `Legacy 2`/`Legacy 10` sort regressions. Xcode toolchain `swift test`
  passed with 70 Swift Testing tests.
- 2026-05-19 - Second implementation review found no actionable findings from
  domain/API or QA reviewers.
- 2026-05-19 - Prepared the coherent SecurityInfo enum modeling slice for
  commit and push.

## External References

- N/A - Derived from current repository implementation.
