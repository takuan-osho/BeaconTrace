# Deterministic Network Ordering

## Metadata

- **ID**: T-dedup
- **Type**: Task Design
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: scanning/domain reviewer, macOS UI reviewer, QA reviewer
- **Status**: In Progress
- **Date**: 2026-05-19

## Links

- **Analysis**: N/A - Follow-up from adversarial review of PR #3
- **Requirements**: [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-dedup plan](plan.md)
- **Issue**: N/A - No GitHub issue linked
- **PR**: N/A - Local follow-up branch

## Objective

Make scan result ordering and duplicate-row selection deterministic when RSSI
and the existing preference dimensions are tied, so repeated scans and tests do
not depend on `Dictionary` value order or CoreWLAN array order.

## Problem Statement

`CoreWLANScanner.deduplicatedNetworks(from:)` reduces converted networks into a
dictionary keyed by `NetworkObservationID` and returns `Array(values)`.
Dictionary value order is not a stable UI contract. The production scan path
then sorts the deduplicated array only by descending RSSI, so rows with equal
RSSI can still appear in nondeterministic order.

Within one duplicate group, `isPreferred(_:over:)` currently prefers connected
rows, rows with an SSID, and stronger RSSI. If all three dimensions tie, the
first input row wins. That can hide deterministic differences such as channel
band, primary channel, width, security kind, or exact identifier string.

## Proposed Design

Add shared deterministic ordering helpers in `BeaconTraceCore` so the app
target, analysis models, privacy aliasing, and tests can use the same pure
contracts without import cycles. The standard scan display-order helper should
sort by:

1. Stronger RSSI first.
2. Connected networks first when RSSI ties.
3. Networks with an SSID before hidden/nameless rows when the above tie.
4. `NetworkObservationID.value` using `localizedStandardCompare`, then exact
   string comparison when localized comparison returns `.orderedSame`.
5. Core-owned `WiFiBand` rank: `.twoPointFourGHz`, `.fiveGHz`, `.sixGHz`, then
   `.unknown`; never localized display text.
6. `channel.primary`.
7. Normalized `widthMHz`, with known width before missing width, then larger
   width.
8. `security.kind` using `SecurityKind` ordering.
9. `channel.block` lower and upper bounds when present, with present bounds
   before missing bounds.
10. If all stable intrinsic fields are equal, the comparator may treat the rows
   as equal; it must not use `observedAt` because production assigns that during
   CoreWLAN conversion.

Use this comparator in a composed production helper, for example
`deduplicatedAndDisplaySortedNetworks(from:)`, instead of separately calling
`deduplicatedNetworks(from:)` and `.sorted { lhs.rssi > rhs.rssi }`. The
production `scan()` method must call that composed helper directly after
CoreWLAN conversion; tests and review must check the helper is wired into the
production path, not merely added beside it. This preserves the existing primary
sort by RSSI while defining stable behavior for ties and avoids depending on
`Dictionary.values` order.

Analysis and UI surfaces that re-sort networks must either use the same stable
tie-break contract or declare their own stable override:

- Default table ordering should be RSSI-first with the same deterministic
  tie-breaks as standard scan display order. Extract the default table ordering
  path into a pure helper that tests can call, and ensure the helper applies the
  deterministic fallback after its RSSI comparison instead of relying on
  `sorted(using:)` stability. User-selected table sorts may continue to use the
  selected column comparators only; this slice covers the default RSSI-first
  table order.
- `AnalysisSurfaceModel.strongestSignals` should preserve the stable signal-row
  order.
- Channel occupancy may keep channel-first ordering, but same-channel and
  same-RSSI rows must use deterministic tie-breaks.
- Channel occupancy legend ordering should be extracted to a pure helper. It
  may keep connected-first and RSSI-first priorities, but same connected state
  and same RSSI rows must use deterministic fallback ordering.

For duplicate selection inside the same `NetworkObservationID`, keep the current
semantic preference order:

1. Connected row wins.
2. Row with an SSID wins.
3. Stronger RSSI wins.

When those are all tied, choose by a new duplicate tie-break comparator that is
deterministic but does not override the existing preference priorities:

1. Wi-Fi band rank: `.twoPointFourGHz`, `.fiveGHz`, `.sixGHz`, then `.unknown`.
2. Lower primary channel.
3. Larger known channel width, with known width preferred over missing width.
4. Security kind using `SecurityKind` ordering.

The duplicate tie-breaker intentionally does not use `NetworkObservationID.value`
because all rows in the same duplicate group share the same identity by
definition. If duplicate rows remain indistinguishable after these intrinsic
fields, the first row may remain selected because there is no stable semantic
difference left to choose from.

The task does not change `NetworkObservationID`. BSSID-missing observations keep
the existing `ephemeral:<ssid>` / `ephemeral:hidden` merge behavior. This is a
known current behavior, not a new tie-break decision.

Privacy Mode must not derive visible alias ordinals from raw SSID/BSSID
lexicographic order. `PrivacyDisplayContext` should assign aliases from a
privacy-safe measurement order independent of the production raw-ID fallback.
The privacy-safe comparator excludes raw identifiers and connected state: RSSI,
band rank, channel, width, security, and channel block. If two networks are
still indistinguishable by privacy-safe fields, alias assignment uses a stable
non-lexicographic digest of `NetworkObservationID.value` as the final
tie-breaker. This keeps aliases stable across input permutations without making
the visible alias order follow raw SSID/BSSID lexicographic order. If two
different identifiers collide on that digest, preserving input order is
acceptable because adding a raw-ID lexical fallback would reintroduce the
privacy leak this comparator avoids.

## Non-Goals

- Do not change the deduplication key or merge multiple BSSIDs for the same
  SSID.
- Do not persist scan order between launches.
- Do not add UI selection, row pinning, or user-configurable sort behavior.
- Do not alter privacy-mode redaction semantics.
- Do not change the primary production sort away from RSSI-first ordering.

## Test Design

- Add a `CoreWLANScanner` test proving the composed production helper returns a
  stable order for multiple networks with equal RSSI and different BSSIDs in
  forward and reversed input order.
- Add a review gate proving `CoreWLANScanner.scan()` delegates post-conversion
  ordering to the composed helper instead of keeping a separate inline `.sorted
  { lhs.rssi > rhs.rssi }`. The helper behavior itself should be unit-tested;
  the `scan()` wiring remains a code-review gate because exercising it would
  require CoreWLAN scan integration rather than pure unit tests.
- Add a regression where stronger RSSI still wins over connected or named
  weaker rows in production display order.
- Add a duplicate-selection test where connected, SSID presence, and RSSI are
  tied, and assert the channel/security tie-breaker picks the same row
  regardless of input order.
- Add production-order comparator tests with same-RSSI `Legacy 2`/`Legacy 10`
  style identifiers or BSSIDs to prove localized-standard natural ordering, and
  a separate fixture where localized comparison is `.orderedSame` but exact
  strings differ to prove the final tie-breaker.
- Add model-boundary tests for `AnalysisSurfaceModel.strongestSignals`, channel
  occupancy same-channel/same-RSSI ties, a pure default table sort helper that
  asserts equal-RSSI rows retain deterministic fallback ordering after the
  table's default sort path, and a pure chart legend helper that asserts
  same-connected/same-RSSI rows do not fall back to upstream order.
- Add Privacy Mode alias-order tests using forward/reversed or shuffled input
  fixtures with raw identifiers ordered opposite to measurement order, and
  assert each network receives the same alias ordinal from privacy-safe
  measurement ordering in every permutation.
- Keep existing tests for connected preference and named-row preference.
- Run full SwiftPM tests with the Xcode toolchain.

## Review Design

Run adversarial reviews after documentation and implementation:

- Scanning/domain reviewer: checks that the comparator preserves existing
  preference priorities and does not accidentally merge distinct networks.
- macOS UI reviewer: checks that the scan result order remains RSSI-first and
  stable for table/chart consumers.
- QA reviewer: checks same-RSSI, duplicate-tie, reverse-input, and comparator
  edge coverage.

Accepted findings must be fixed and reviewed again until no reviewer identifies
an actionable blocker or high-value correction for this slice.

## Commit Traceability

Implementation commits for this task should reference:

- `Implements: FR-5nsmh`
- `Related ADR: ADR-ifyc8`
- `Task: T-dedup`

## External References

- N/A - Based on current repository implementation.
