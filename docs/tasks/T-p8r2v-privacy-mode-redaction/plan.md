# Privacy Mode Redaction Plan

## Metadata

- **ID**: T-p8r2v
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Privacy reviewer, macOS SwiftUI reviewer, QA reviewer, accessibility reviewer
- **Status**: Completed
- **Date**: 2026-05-18

## Links

- **Analysis**: [AN-u7n4q](../../analysis/AN-u7n4q-privacy-mode-sharing-analysis.md)
- **Requirements**: [FR-q9x2p](../../requirements/FR-q9x2p-privacy-mode-sensitive-display-redaction.md), [NFR-6m3kd](../../requirements/NFR-6m3kd-privacy-mode-leakage-resistance.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md), [ADR-esxfh](../../adr/ADR-esxfh-native-analysis-surface-rendering.md), [ADR-h4s9a](../../adr/ADR-h4s9a-privacy-mode-display-redaction.md)
- **Tasks**: [T-p8r2v design](design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Phases

### Phase 1: Traceable Documentation

Status: Completed.

1. Completed - Create analysis, functional requirement, non-functional
   requirement, ADR, task design, and task plan.
2. Completed - Run multi-persona adversarial review of the documentation.
3. Completed - Fix accepted findings and repeat review until no blocking
   documentation-quality gaps remain.
4. Completed - Commit and push the documentation slice with the `gcm` skill.

### Phase 2: Presentation Privacy Model

Status: Completed.

1. Completed - Add display privacy types and alias generation.
2. Completed - Build one `PrivacyDisplayContext` per scan snapshot before filtering and
   model splitting.
3. Completed - Update `AnalysisSurfaceModel`, `SignalRowModel`, and
   `ChannelOccupancyModel` to accept privacy display configuration.
4. Completed - Add deterministic unit tests for normal and Privacy Mode presentation output,
   alias consistency, raw ID non-rendering, equal-RSSI tie ordering, and alias
   reset.
5. Completed - Commit the model slice with the `gcm` skill.

### Phase 3: UI and Settings Integration

Status: Completed.

1. Completed - Add Privacy Mode state to `SettingsStore`.
2. Completed - Add a MainActor transition shared by toolbar and Settings toggles so
   enabling Privacy Mode clears visible search text.
3. Completed - Add toolbar and Settings controls with localized strings and Japanese
   translations.
4. Completed - Pass Privacy Mode into `ContentView`, `NetworkTableView`, and
   `AnalyzerChartsView`.
5. Completed - Clear and disable raw identifier search while Privacy Mode is active, with a
   visible and accessible disabled reason.
6. Completed - Remove row-level and series-level connected indicators while Privacy Mode is
   active.
7. Completed - Commit the UI integration slice with the `gcm` skill.

### Phase 4: Leakage Audit and Review Loop

Status: Completed.

1. Completed - Expand fixture coverage for the Privacy fixture matrix.
2. Completed - Audit visible text, tooltips, accessibility strings, chart labels, table copy,
   future image/share/export paths, CSV export, logs, and fixture artifacts.
3. Completed - Run privacy, SwiftUI, QA, and accessibility subagent reviews.
4. Completed - Fix accepted findings and repeat review until no blocking gap remains.
5. Completed - Commit review fixes with the `gcm` skill.

### Phase 5: Verification and Closure

Status: Completed.

1. Completed - Run XcodeBuildMCP `swift_package_test`.
2. Completed - Run `./script/build_and_run.sh --verify-fixture` as a launch smoke check.
3. Completed - Inspect the running fixture app with Privacy Mode enabled after
   clearing the local no-window restoration state.
4. Completed - Inspect tooltip/help surfaces, VoiceOver or Accessibility Inspector output,
   table/charts/legend/hidden accessibility list, disabled search semantics,
   and sentinel-string absence.
5. Completed - Static-review all `Logger` and `OSLog` call sites.
6. Completed - Record validation results in this plan.
7. N/A - No PR was requested for this implementation pass.

## Acceptance Criteria

- Privacy Mode is available from the main UI and has visible active-state
  feedback.
- Privacy Mode hides raw SSID, BSSID, hidden-SSID BSSID fallback, connected AP
  identity, search text, tooltips, and accessibility identifier output.
- RSSI, signal quality, band, channel, width, security, and aggregate scan
  usefulness remain visible.
- Redaction does not preserve source string length or BSSID prefixes.
- Raw scan snapshots remain memory-only and are not persisted.
- The only persisted Privacy Mode value is the boolean preference.
- Alias maps, raw query text, selected BSSID, and scan snapshots do not survive
  app relaunch.
- Connected AP identity is not exposed through row-level or series-level UI,
  sorting, accessibility, tooltips, copy, or export output.
- Copy and export output use privacy-mode presentation values or are disabled.
- Existing scan, filter, chart, settings, localization, and export behavior
  does not regress.
- Unit tests and fixture verification pass.

## Validation Log

- 2026-05-18 - Started Privacy Mode TDL documentation from AN-u7n4q,
  FR-q9x2p, NFR-6m3kd, ADR-h4s9a, and T-p8r2v.
- 2026-05-18 - First adversarial documentation review found gaps in AX
  coverage, Settings/search state transition, alias consistency, connected AP
  policy, copy/export/log validation, fixture coverage, localization, and
  persistence semantics. Updated docs to make those requirements explicit.
- 2026-05-18 - Second adversarial documentation review found no remaining
  blockers after tightening future raw export behavior to be blocked while
  Privacy Mode is active.
- 2026-05-18 - Added `PrivacyDisplayContext`, privacy-aware analysis surface
  models, and deterministic presentation tests. XcodeBuildMCP
  `swift_package_test` for `AnalysisSurfaceModelTests` passed.
- 2026-05-18 - Added Privacy Mode toolbar and Settings controls, localized
  labels, fixture matrix coverage, redacted CSV connected-state handling, and
  privacy-aware table/chart rendering. XcodeBuildMCP `swift_package_build` and
  full `swift_package_test` passed. `./script/build_and_run.sh --verify-fixture`
  passed as a launch smoke check.
- 2026-05-18 - Computer Use verified fixture Privacy Mode enabled: visible and
  accessibility output used aliases and protected BSSID text, sidebar search was
  removed with a visible disabled explanation, and the table no longer rendered
  a connected column.
- 2026-05-18 - First implementation review loop found blockers in disabled
  search affordance semantics, Settings toggle search clearing, filtered
  connected summary inference, and Privacy Mode accessibility/help
  discoverability. Fixed the shared Privacy Mode transition, made privacy-mode
  display and CSV filtering ignore raw identifier query text, kept a disabled
  labeled search affordance, hid the connected summary metric in Privacy Mode,
  and added explicit redaction help/accessibility copy.
- 2026-05-18 - Added fixture matrix tests for duplicate SSIDs, missing BSSID,
  fully hidden identifiers, connected-state neutralization, fixed BSSID
  redaction, fallback width handling, and per-context alias reset. XcodeBuildMCP
  `swift_package_build` and full `swift_package_test` passed with no warnings.
  `./script/build_and_run.sh --verify-fixture` passed as a launch smoke check.
- 2026-05-18 - Runtime Computer Use re-check is blocked locally because the
  relaunched BeaconTrace process has no CG window or accessibility window even
  when launched with fixture mode, foreground launch flags, and state
  restoration ignored. App-specific saved-state deletion was not performed
  because it requires explicit user approval outside the repository.
- 2026-05-18 - After explicit user approval, removed BeaconTrace's app-specific
  saved window state and relaunched the fixture app. Computer Use verified
  Privacy Mode enabled with a labeled disabled search affordance, no connected
  summary metric, no connected table column, alias-only visible SSID labels,
  protected BSSID values, explicit AX/help redaction descriptions, and no raw
  fixture SSID/BSSID identifiers in the main accessibility tree.

## External References

- N/A - Derived from local analysis, requirements, and ADRs.
