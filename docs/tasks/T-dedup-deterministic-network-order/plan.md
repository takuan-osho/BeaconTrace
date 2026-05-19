# Deterministic Network Ordering Plan

## Metadata

- **ID**: T-dedup
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: scanning/domain reviewer, macOS UI reviewer, QA reviewer
- **Status**: In Progress
- **Date**: 2026-05-19

## Links

- **Analysis**: N/A - Follow-up from adversarial review of PR #3
- **Requirements**: [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-dedup design](design.md)
- **Issue**: N/A - No GitHub issue linked
- **PR**: N/A - Local follow-up branch

## Phases

### Phase 1: TDL Setup and Documentation Review

Status: Completed.

1. Completed - Create this TDL task design and plan.
2. Completed - Run scanning/domain, macOS UI, and QA adversarial review of the
   documentation.
3. Completed - Fix accepted documentation findings and repeat review until no
   actionable findings remain.

### Phase 2: Deterministic Ordering Implementation

Status: Completed.

1. Completed - Add a deterministic scan display-order comparator.
2. Completed - Use the comparator in a composed production helper after
   deduplication in the production scan path.
3. Completed - Add deterministic duplicate-selection tie-breaks after connected,
   SSID presence, and RSSI.
4. Completed - Apply the same stable tie-break contract at analysis/table/chart
   boundaries or add explicit stable overrides where a surface intentionally
   sorts differently, including chart legend ordering.
5. Completed - Update Privacy Mode alias assignment to use privacy-safe
   measurement ordering rather than raw identifier lexicographic ordering.
6. Completed - Extract pure helpers for the default table RSSI-first sort fallback
   and chart legend ordering, then test them directly.
7. Completed - Add focused tests for same-RSSI helper ordering,
   stronger-RSSI priority, reverse-input duplicate
   ties, legacy/natural identifier ordering, exact string fallback, model
   boundary sorting, default table sorting, chart legend ordering, and privacy
   alias permutation stability.

### Phase 3: Validation and Review Loop

Status: In Progress.

1. Completed - Run SwiftPM tests with the Xcode toolchain.
2. Pending - Run adversarial implementation review.
3. Pending - Fix accepted findings and repeat review until no actionable
   findings remain.

### Phase 4: Commit and Push

Status: Pending.

1. Pending - Stage the coherent deterministic ordering slice.
2. Pending - Generate a `gcm`-style commit message from staged changes.
3. Pending - Commit and push the branch.

## Acceptance Criteria

- Production scan result ordering remains RSSI-first.
- Same-RSSI rows have deterministic tie-breaks that do not depend on
  `Dictionary` value order or CoreWLAN input order.
- Stronger RSSI still wins over connected, named, or identifier tie-breaks in
  production display order.
- Duplicate selection preserves existing connected, named, and stronger RSSI
  priorities.
- Duplicate selection has deterministic behavior when existing preference
  dimensions tie.
- Completely indistinguishable duplicate rows may remain first-input wins
  because no stable intrinsic distinction remains.
- BSSID-missing observations keep the existing `ephemeral:<ssid>` /
  `ephemeral:hidden` merge behavior.
- Analysis/table/chart model ordering has stable tie-breaks where those surfaces
  re-sort data.
- Default table RSSI-first sorting has a testable deterministic fallback helper;
  user-selected table sorts are out of scope for this slice.
- Channel occupancy chart legend sorting has a testable deterministic fallback
  helper.
- Privacy Mode alias ordinals are not assigned from raw SSID/BSSID
  lexicographic order and are stable across input permutations when the
  non-lexicographic identifier digest does not collide.
- Tests cover reverse input order for duplicate tie-breaks.
- Tests cover same-RSSI display ordering.
- Full SwiftPM tests pass with the Xcode toolchain.
- Reviewers find no remaining actionable blocker or high-value correction for
  this slice.

## Validation Log

- 2026-05-19 - Created follow-up TDL task for deterministic deduplication and
  scan result ordering before making scanner edits.
- 2026-05-19 - First adversarial documentation review found that `observedAt`
  is not deterministic, band order and BSSID-missing merge behavior were
  under-specified, scanner-only tests would miss production helper and model
  sorting, and raw identifier ordering could leak through Privacy Mode aliases.
  Updated the design and plan to remove `observedAt`, define band rank, keep
  current BSSID-missing merge semantics explicit, require a composed production
  helper, extend tests to model/table/chart boundaries, and assign privacy
  aliases from privacy-safe measurement order.
- 2026-05-19 - Second documentation review found remaining API-boundary and
  testability gaps: the shared comparator needed to live in `BeaconTraceCore`,
  production `scan()` wiring needed an explicit gate, Privacy Mode aliasing
  needed a comparator independent from raw-ID production fallback, and default
  table ordering needed a pure testable helper. Updated the design and plan to
  require those boundaries and permutation tests.
- 2026-05-19 - Third documentation review found chart legend ordering was still
  a view-level re-sort gap, `Wi-Fi band display value` and exact
  channel/security wording were ambiguous, and the default table helper needed
  to apply fallback after RSSI comparison rather than rely on `sorted(using:)`
  stability. Updated the design and plan to require core-owned band rank,
  concrete comparable channel/security fields, a default table ordering helper,
  and a chart legend ordering helper.
- 2026-05-19 - Implemented `NetworkOrdering` in `BeaconTraceCore`, routed
  scanner dedup/display sorting, duplicate tie-breaks, analysis model sorting,
  Privacy Mode alias assignment, default table ordering, and chart legend
  ordering through deterministic helpers. Added regression tests for
  same-RSSI ordering, RSSI priority, reverse-input duplicate tie-breaks,
  privacy alias permutation stability, table default ordering, and chart legend
  fallback ordering. Xcode toolchain `swift test` passed with 78 Swift Testing
  tests.
- 2026-05-19 - First implementation review found signal/table ordering diverged
  from the production display comparator, Privacy Mode row/channel ordering
  could fall back to raw IDs when privacy-safe fields tied, table/chart helper
  tests were still fed by already-sorted model output, and exact string
  fallback after localized comparison was not directly tested. Updated row
  models with privacy-aware sort identifiers, made signal/table ordering mirror
  production display order, added direct exact-fallback coverage, and changed
  view-helper tests to use reversed inputs. Xcode toolchain `swift test` passed
  with 80 Swift Testing tests.
- 2026-05-19 - Second implementation review found standard row ordering still
  lacked scanner SSID-presence priority, Privacy Mode aliasing still depended
  on input order when only raw identifiers differed, and privacy tests did not
  bind aliases back to underlying network identities. Added internal
  SSID-backed sort metadata, used privacy aliases as model sort identifiers,
  added a stable non-lexicographic identifier digest for privacy-alias ties,
  and strengthened privacy/channel tests. Xcode toolchain `swift test` passed
  with 83 Swift Testing tests.
- 2026-05-19 - Third implementation review found the raw-identifier privacy
  alias test mirrored the production comparator, duplicate tie-break tests only
  covered the band dimension, and the table helper test did not share the
  production default sort order source. Added a hard-coded digest-vs-lexical
  privacy alias fixture, focused duplicate tie-break tests for channel, width,
  and security, and `NetworkTableView.defaultSortOrder` shared by production
  and tests. Xcode toolchain `swift test` passed with 86 Swift Testing tests.
- 2026-05-19 - Fourth implementation review found the TDL still described
  `scan()` wiring as test-proven even though the pure unit tests validate the
  composed helper and reviewers verify the `scan()` call site. Updated the TDL
  to make `scan()` wiring a review gate and keep helper behavior as the unit
  test target.
- 2026-05-19 - Focused re-review found the privacy alias comparator still had a
  raw-ID lexical fallback after the non-lexicographic digest, conflicting with
  the privacy comparator contract. Removed the raw fallback and documented that
  digest collisions may preserve input order rather than leak raw lexical order.

## External References

- N/A - Derived from current repository implementation.
