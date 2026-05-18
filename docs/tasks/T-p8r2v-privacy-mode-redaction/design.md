# Privacy Mode Redaction

## Metadata

- **ID**: T-p8r2v
- **Type**: Task Design
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Privacy reviewer, macOS SwiftUI reviewer, QA reviewer, accessibility reviewer
- **Status**: In Progress
- **Date**: 2026-05-18

## Links

- **Analysis**: [AN-u7n4q](../../analysis/AN-u7n4q-privacy-mode-sharing-analysis.md)
- **Requirements**: [FR-q9x2p](../../requirements/FR-q9x2p-privacy-mode-sensitive-display-redaction.md), [NFR-6m3kd](../../requirements/NFR-6m3kd-privacy-mode-leakage-resistance.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md), [ADR-esxfh](../../adr/ADR-esxfh-native-analysis-surface-rendering.md), [ADR-h4s9a](../../adr/ADR-h4s9a-privacy-mode-display-redaction.md)
- **Tasks**: [T-p8r2v plan](plan.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Objective

Implement Privacy Mode so BeaconTrace can show real Wi-Fi analysis while
redacting SSID, BSSID, connected AP identity, search text, tooltips, and
accessibility-facing identifier output.

## Proposed Design

Privacy Mode will be owned as nonsensitive settings state in `SettingsStore`.
The only persisted value is the boolean mode choice. Alias maps, search text,
selected identifiers, scan snapshots, and scan history remain memory-only.

The app will expose the mode through the toolbar and Settings window. Both
entry points must flow through one MainActor transition so enabling the mode
always clears identifier search text. The main content area will show a compact
active-state indicator so users can verify the mode before recording or
sharing.

Presentation redaction will be centralized in a small display privacy context:

- Normal mode returns raw display names and normal connected-state display.
- Privacy Mode returns stable network aliases such as `Network 01` and fixed
  BSSID text such as `Protected`.
- One `PrivacyDisplayContext` is built from the scan snapshot before filtering,
  table model generation, chart model generation, or legend generation.
- Alias generation is stable within the current rendered snapshot for a given
  `NetworkObservationID`, but the alias map is not persisted and may reset on a
  new scan or app restart.
- Hidden SSIDs and missing BSSIDs receive the same safe alias treatment.
- Raw `NetworkObservationID.value` and `description` may remain private
  non-rendered identity only. They must not reach UI, help, accessibility,
  logs, exports, copy output, or screenshots.
- Connected-state display is removed from row-level and series-level surfaces
  in Privacy Mode.

`AnalysisSurfaceModel` will accept the privacy context and pass safe values to
`SignalRowModel` and `ChannelOccupancyModel`. `NetworkTableView` and
`AnalyzerChartsView` will consume those safe values for visible text,
accessibility labels, and help text.

Privacy Mode sorting, tie-breaks, `TableColumn(value:)`, chart legend ordering,
and search must use safe aliases or non-identifier radio metrics. Equal-RSSI
ordering must not leak raw SSID lexical order.

The search field will be handled explicitly. Enabling Privacy Mode clears
`FilterState.query`. While Privacy Mode is enabled, the sidebar search UI is
disabled or scoped to safe aliases only. The first implementation should prefer
disabled search because it avoids implying raw identifier search is share-safe.
If search is disabled, it must remain visibly labeled and expose accessible help
explaining that search is unavailable while Privacy Mode hides network
identifiers. If focus was inside the search field, the transition must move
focus predictably.

CSV export remains redacted by default. This task should not introduce raw CSV
export. Copyable and exported representations, including table copy, chart copy,
future image export, share attachments, debug bundles, and CSV, must use
privacy-mode presentation values or be disabled while Privacy Mode is active.
If future export UI offers raw identifiers, it must be blocked while Privacy
Mode is active.

## UI Design

The main toolbar adds a shield-style Privacy Mode toggle near export controls.
The label should use neutral language:

- `Privacy Mode`
- Active badge: `Privacy Mode On`
- Description in Settings: `Hide network identifiers while sharing screenshots or recordings.`

The UI should not promise anonymity. It should describe the behavior as hiding
network identifiers or protecting sensitive display fields.

All new user-facing strings must be added as manual `Localizable.xcstrings`
keys with `LocalizedStringResource` symbols and Japanese translations. Required
keys include Privacy Mode labels, active-state copy, search-disabled copy,
protected BSSID text, and network alias formatting.

When Privacy Mode is active:

- SSID cells and chart labels show safe aliases.
- BSSID cells show a fixed protected token.
- Connected row badges, connected column values, connected-specific chart
  color, symbols, line widths, connected-first ordering, connected legend
  priority, connected accessibility values, connected help text, and connected
  CSV values are removed.
- RSSI, signal quality, band, channel, width, and security remain unchanged.
- Search text is cleared and identifier search is disabled.
- Active state is conveyed through text and control state, not color alone.
- Visible compact labels may stay short, but accessibility phrasing must explain
  alias and redaction meaning, such as `SSID redacted, Network 01` and `BSSID
  hidden by Privacy Mode`.

## Test Design

Unit tests should focus on deterministic presentation output:

1. Sentinel SSID and BSSID values do not appear in privacy-mode row models.
2. Alias values do not reveal source string length.
3. Duplicate SSIDs and hidden SSIDs receive distinct safe aliases when needed.
4. BSSID fallback display is protected when SSID is missing.
5. Connected-state display does not uniquely identify the connected AP in
   Privacy Mode.
6. Normal mode remains unchanged.
7. Enabling Privacy Mode clears raw search text.
8. Toggling Privacy Mode from Settings also clears visible search text.
9. The same network keeps the same alias across table, strongest-signal chart,
   channel occupancy chart, legend, and accessibility rows for one rendered
   snapshot.
10. Equal-RSSI ordering does not follow raw SSID lexical order in Privacy Mode.
11. Raw `NetworkObservationID.value` and `description` never reach display,
    copy, export, accessibility, tooltips, logs, or screenshots in Privacy Mode.
12. CSV generation omits raw SSID, BSSID, OUI prefixes, connected AP identity,
    and sentinel strings.

## Privacy Fixture Matrix

Tests and fixture inspection must cover:

1. Short sentinel SSID.
2. Long sentinel SSID.
3. Duplicate SSIDs with different BSSIDs.
4. Hidden SSID with BSSID.
5. SSID with missing BSSID.
6. Both SSID and BSSID missing.
7. Connected AP.
8. 2.4 GHz, 5 GHz, and 6 GHz bands.
9. Missing width and wide-channel width cases.
10. Equal RSSI rows with different sentinel SSIDs.

## Validation Matrix

Implementation validation must cover:

| Scenario | Expected Privacy Mode behavior |
| --- | --- |
| Existing raw search query before enabling | Query is cleared from visible and accessibility output. |
| Toggle from toolbar | Mode changes and search is cleared. |
| Toggle from Settings | Mode changes and search is cleared. |
| Band and security filters | Filtering still works without rendering raw identifiers. |
| SSID/BSSID table sort descriptors | Sort by safe aliases/protected values or disable raw-backed sorting. |
| Connected sort descriptor | Disabled or neutralized so connected AP row is not revealed. |
| Equal RSSI tie ordering | Does not use raw SSID lexical order. |
| Chart band sync | Alias consistency remains across filtered signal and band-ignoring channel models. |
| Strongest Signals chart | Labels, accessibility, and ordering contain no raw identifiers. |
| Channel Occupancy chart | Labels, legend, accessibility list, and descriptors contain no raw identifiers. |
| CSV and copy output | Uses privacy-mode presentation values or action is disabled. |
| Logs and diagnostics | Sentinel identifiers are absent from log output and diagnostic text. |

Runtime validation should use fixture mode first. Real Wi-Fi inspection may be
performed locally but must not produce committed screenshots or recordings with
raw identifiers.

`./script/build_and_run.sh --verify-fixture` is a launch smoke check. It does
not prove tooltip, accessibility, copy, or redaction quality by itself.
Implementation closure must include explicit inspection of table cell help,
BSSID help, connected help absence, chart accessibility labels and values,
hidden channel accessibility list, toolbar toggle label/value, disabled search
label/help, and sentinel-string absence.

## Review Design

After the first implementation reaches a working state, run adversarial reviews:

- Privacy reviewer: looks for raw SSID/BSSID leakage through visible UI,
  hidden text, exports, logs, screenshots, and copy.
- macOS SwiftUI reviewer: checks HIG fit, Settings/toolbar placement,
  state ownership, and modern SwiftUI usage.
- QA reviewer: checks deterministic coverage, fixture scenarios, and regression
  risk around filtering, sorting, charts, and CSV export.
- Accessibility reviewer: checks VoiceOver-facing strings, help text, disabled
  search behavior, and whether redaction remains understandable.

Accepted findings must be fixed and reviewed again until no reviewer identifies
a blocking privacy, correctness, accessibility, UX, or test gap.

## Commit Traceability

Implementation commits for this task should reference:

- `Implements: FR-q9x2p`
- `Satisfies: NFR-6m3kd`
- `Related ADR: ADR-h4s9a`
- `Task: T-p8r2v`

## External References

- Apple Developer Documentation: SwiftUI `privacySensitive(_:)`
- Apple Developer Documentation: SwiftUI `redacted(reason:)`
- Apple Developer Documentation: OSLogPrivacy
- Apple Developer Documentation: `NSWindow.SharingType.none`
