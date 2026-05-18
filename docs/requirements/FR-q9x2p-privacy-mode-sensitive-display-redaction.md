# Privacy Mode Sensitive Display Redaction

## Metadata

- **ID**: FR-q9x2p
- **Type**: Functional Requirement
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Privacy reviewer, macOS SwiftUI reviewer, QA reviewer, accessibility reviewer
- **Status**: Accepted
- **Date**: 2026-05-18

## Links

- **Analysis**: [AN-u7n4q](../analysis/AN-u7n4q-privacy-mode-sharing-analysis.md)
- **Requirements**: [NFR-6m3kd](NFR-6m3kd-privacy-mode-leakage-resistance.md)
- **Related ADRs**: [ADR-ifyc8](../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md), [ADR-h4s9a](../adr/ADR-h4s9a-privacy-mode-display-redaction.md)
- **Tasks**: [T-p8r2v](../tasks/T-p8r2v-privacy-mode-redaction/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

BeaconTrace users need to share screenshots and recordings of real Wi-Fi
analysis without exposing SSID, BSSID, or adjacent personal identifiers. The
app should preserve useful radio-analysis values while replacing sensitive
display values with non-identifying labels.

## Requirement

BeaconTrace must provide a user-controlled Privacy Mode that redacts sensitive
network identifiers from visible UI, accessibility output, tooltips, and export
paths while preserving useful Wi-Fi analysis values.

## Functional Behavior

1. Privacy Mode must be toggleable from the main app UI.
2. Privacy Mode must have a visible active-state indicator while enabled.
3. Privacy Mode must replace SSID display names with stable non-identifying
   aliases that do not reveal original string length.
4. Privacy Mode must replace BSSID display values with a fixed protected token
   that does not reveal address length, prefix, OUI, or vendor hints.
5. Privacy Mode must prevent hidden SSIDs from falling back to raw BSSID display
   text.
6. Privacy Mode must apply the same safe labels to:
   - Network table cells.
   - Strongest Signals chart labels.
   - Channel Occupancy legend labels.
   - Chart accessibility labels, values, descriptions, hints, custom content,
     descriptors, and summaries.
   - Off-screen accessibility-only summary text.
   - Table row summaries.
   - Help tooltips.
7. Privacy Mode must preserve RSSI, signal quality, band, channel, width, and
   security classification.
8. Privacy Mode must remove all per-row and per-series connected AP indicators,
   including badges, connected columns, connected sort keys, connected-first
   ordering, connected-specific colors, symbols, line widths, accessibility
   values, help text, legend priority, and CSV values. Only aggregate
   connection status may remain, and it must not identify a row.
9. Enabling Privacy Mode must clear any existing SSID/BSSID search query.
10. While Privacy Mode is enabled, identifier search must be disabled or limited
    to safe aliases only.
11. CSV export must remain redacted by default and must not become less private
    because Privacy Mode exists.
12. All copyable and exported representations, including table copy, chart
    copy, chart accessibility export, future PNG/image export, share
    attachments, debug bundles, and CSV, must use privacy-mode presentation
    values or be disabled while Privacy Mode is active.
13. Raw scan data may remain in process memory for local filtering, analysis,
    and export decisions, but raw identifiers must not be rendered when Privacy
    Mode is active.
14. Both toolbar and Settings-window toggles must flow through a MainActor
    transition that clears identifier search text. Toggling Privacy Mode from
    Settings must clear the visible `.searchable` field just like toggling from
    the toolbar.
15. When Privacy Mode disables search, the empty search control must remain
    visibly labeled, expose an accessible disabled reason, avoid retaining the
    old value in visible or accessibility output, and move focus predictably if
    focus was inside the search field.
16. Privacy Mode active state must be conveyed by text and control state, not
    color alone, and VoiceOver must announce the toggle name and on/off state.
17. New Privacy Mode strings must use manual `Localizable.xcstrings` keys,
    generated `LocalizedStringResource` symbols, and Japanese translations.

## Acceptance Criteria

1. A user can enable and disable Privacy Mode without starting a new scan.
2. With Privacy Mode enabled, screenshots of the main window do not show raw
   SSID or BSSID values from fixture data.
3. With Privacy Mode enabled, the accessibility tree does not include raw SSID
   or BSSID values from fixture data in labels, values, descriptions, help,
   hints, custom content, chart descriptors, table row summaries, or off-screen
   accessibility-only content.
4. With Privacy Mode enabled, help tooltips do not include raw SSID or BSSID
   values from fixture data.
5. With Privacy Mode enabled, RSSI, signal quality, band, channel, width, and
   security values remain visible and testable.
6. With Privacy Mode enabled, the connected network is not uniquely identified
   by name, BSSID, badge text, column value, sort order, legend priority,
   accessibility value, tooltip, CSV value, color, symbol, or line width.
7. Enabling Privacy Mode clears the search query and prevents raw query text
   from staying visible.
8. Disabling Privacy Mode restores normal identifier display without requiring
   a new scan.
9. Deterministic CSV generation tests prove Privacy Mode and default export
   omit raw SSID, BSSID, OUI prefixes, connected AP identity, and sentinel
   strings.
10. The implementation includes deterministic tests proving raw fixture
    identifiers do not appear in privacy-mode presentation models.
11. Toggling Privacy Mode from the Settings window clears visible search text.
12. VoiceOver or Accessibility Inspector validation confirms Privacy Mode state,
    disabled search reason, alias meaning, protected BSSID meaning, and
    sentinel-string absence.

## Non-Goals

- Do not promise full anonymization of the radio environment.
- Do not block screenshots or screen recording at the windowing-system level.
- Do not add third-party privacy, analytics, or screen-capture frameworks.
- Do not persist scan snapshots, raw SSID/BSSID search text, or scan history.
- Do not add raw CSV export in this task.

## External References

- [AN-u7n4q Privacy Mode Sharing Analysis](../analysis/AN-u7n4q-privacy-mode-sharing-analysis.md)
