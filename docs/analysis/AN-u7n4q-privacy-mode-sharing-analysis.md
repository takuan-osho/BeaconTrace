# Privacy Mode Sharing Analysis

## Metadata

- **ID**: AN-u7n4q
- **Type**: Analysis
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Privacy reviewer, macOS SwiftUI reviewer, QA reviewer, accessibility reviewer
- **Status**: Active
- **Date**: 2026-05-18

## Links

- **Analysis**: N/A - This document is the privacy sharing analysis
- **Requirements**: [FR-q9x2p](../requirements/FR-q9x2p-privacy-mode-sensitive-display-redaction.md), [NFR-6m3kd](../requirements/NFR-6m3kd-privacy-mode-leakage-resistance.md)
- **Related ADRs**: [ADR-ifyc8](../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md), [ADR-esxfh](../adr/ADR-esxfh-native-analysis-surface-rendering.md), [ADR-h4s9a](../adr/ADR-h4s9a-privacy-mode-display-redaction.md)
- **Tasks**: [T-p8r2v](../tasks/T-p8r2v-privacy-mode-redaction/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Purpose

BeaconTrace needs a share-safe display mode for screenshots, screen
recordings, demos, and support conversations. Users want to preserve real
signal strength, channel, band, width, security, and congestion information
while hiding identifiers that can reveal a home, office, device, or current
location.

This analysis identifies which values are sensitive, where those values can
leak through the current UI, and which implementation strategy gives the best
balance of usefulness, reliability, and maintainability.

## Current Privacy Baseline

The accepted architecture already treats Wi-Fi scan output as local sensitive
data:

- SSID and BSSID are sensitive because they can identify a place or access
  point.
- Scan snapshots, search text, selected BSSID, and scan history are not
  persisted in `@SceneStorage` or `@AppStorage`.
- Local logs avoid SSID and BSSID by default.
- CSV export redacts SSID and BSSID by default.
- Visual evidence committed or attached to review artifacts must use fixture
  data unless identifiers are redacted.

The missing capability is a runtime display mode that protects the same data
when the live app window is shared.

## Sensitive Data Inventory

| Data | Sensitivity | Share-mode handling |
| --- | --- | --- |
| SSID | High | Replace with stable aliases such as `Network 01`. Do not preserve length. |
| BSSID | High | Replace with a fixed protected token. Do not show prefixes or vendor OUIs. |
| Hidden SSID fallback to BSSID | High | Replace with a stable alias; do not reveal BSSID as display name. |
| Connected AP identity | High | Remove row-level and series-level indicators because it identifies the user's current network. |
| Search query | High when it contains SSID/BSSID text | Clear, disable, or visibly protect while Privacy Mode is active. |
| Accessibility labels and hidden text | High if raw identifiers are included | Use the same display-safe aliases as visible text. |
| Help tooltips | High if raw identifiers are included | Use the same display-safe aliases as visible text. |
| Copy and export output | High | Use privacy-mode presentation values or disable the action while Privacy Mode is active. |
| CSV export | High | Keep redacted default. Privacy Mode must not make raw export easier. |
| Logs and diagnostics | High | Continue using OSLog privacy markers and avoid per-network records. |
| Last scan time and observed time | Medium | Usually useful, but can reveal when a person was at a place. Consider hiding in stricter sharing contexts. |
| RSSI, band, channel, width, security | Low to medium | Keep visible because these are the core analysis values. |
| Network count and crowded channel shape | Medium | Keep visible; note that a dense radio fingerprint is not full anonymization. |

## Current Exposure Points

The primary visible exposure points are:

1. Network table SSID and BSSID columns.
2. Strongest Signals chart labels.
3. Channel Occupancy chart accessibility labels.
4. Channel Occupancy legend chips.
5. Channel Occupancy off-screen accessibility list.
6. Search field contents and prompt interaction.
7. Connected badge, connected table column, connected sort value, connected
   legend priority, and connected chart styling.
8. Table copy, chart copy, future image export, share attachments, debug
   bundles, and CSV rows.
9. Test, visual validation, and review artifacts.

The current `SignalRowModel` and `ChannelOccupancyModel` store display names
derived directly from `WiFiNetwork.ssid` and `WiFiNetwork.bssid`. That makes
the model layer the best place to introduce display redaction, because all
tables and charts already flow through these presentation models.

## Candidate Approaches

### Approach A: SwiftUI Redaction Modifiers Only

Apply `.privacySensitive()` to sensitive `Text` views and use
`.redacted(reason: .privacy)` when Privacy Mode is enabled.

Pros:

- Uses built-in SwiftUI concepts.
- Small visual diff.
- Can be combined with system privacy redaction on platforms that expose it.

Cons:

- The real text may still drive layout, truncation, sorting, accessibility, or
  tooltips unless every call site is audited.
- Redaction skeleton width can reveal approximate string length.
- It does not naturally protect chart axis labels or hidden accessibility
  strings.

Assessment: useful as a secondary defense, not sufficient as the primary
Privacy Mode implementation.

### Approach B: Mutate Scan Data Before It Reaches the UI

Create a redacted copy of `WiFiNetwork` values before publishing snapshots.

Pros:

- Strongly prevents raw identifiers from reaching views.
- Existing views need fewer changes.

Cons:

- Breaks filtering, deduplication, connected AP comparison, and future drilldown
  behavior that may need raw local identifiers in memory.
- Risks confusing export and diagnostic logic.
- Makes mode toggling destructive unless a raw snapshot is also retained.

Assessment: too invasive for a display mode. BeaconTrace should keep raw scan
values local and memory-only, then derive safe display state.

### Approach C: Presentation-Model Redaction

Keep `WiFiNetwork` unchanged. Add a display privacy context that maps network
observation IDs to stable non-identifying aliases for presentation models.
Tables, charts, accessibility, and help text render only the safe display
fields while Privacy Mode is enabled.

Pros:

- Preserves raw local analysis behavior while making display output safe.
- Centralizes redaction where visible UI models are already created.
- Supports stable aliases across table, charts, and legends.
- Does not preserve identifier length, OUI, punctuation, or vendor hints.
- Easy to test without Wi-Fi hardware.

Cons:

- Every view that bypasses presentation models must be audited.
- Search and connected-state behavior require explicit product decisions.

Assessment: recommended primary approach.

### Approach D: Capture Detection or Window Capture Blocking

Try to detect screen recording or prevent the app window from being captured.

Pros:

- Attractive as automatic protection in theory.

Cons:

- macOS support is not equivalent to iOS/iPadOS scene capture APIs.
- AppKit `NSWindow.SharingType.none` is documented as legacy and should not be
  used to hide content from capture.
- Capture detection cannot cover every sharing workflow or external camera.

Assessment: do not rely on this for BeaconTrace. Manual Privacy Mode is more
predictable and easier to validate.

## Recommended Scenario

Add an explicit user-controlled **Privacy Mode**:

1. The toolbar exposes a shield-style toggle and a visible active-state badge.
2. Settings exposes the same preference. The persisted value is only the
   boolean mode choice; alias maps, search text, selected identifiers, and scan
   snapshots remain memory-only.
3. When enabled, visible and accessibility-facing network identifiers are
   replaced with stable aliases and fixed protected tokens.
4. RSSI, signal percentage, band, channel, width, security, and aggregate counts
   remain visible.
5. Connected AP identity is removed from every row-level and series-level
   surface. Only aggregate connection counts may remain.
6. Search text is cleared when enabling Privacy Mode and the search field is
   disabled or made identifier-safe while enabled.
7. Copy and export outputs use privacy-mode presentation values or are disabled
   while Privacy Mode is active.
8. CSV export remains redacted by default. Any future raw export must require
   an explicit user action outside Privacy Mode.

## Privacy Boundary

Privacy Mode is a display redaction feature, not full anonymization. Even with
identifiers hidden, a channel/RSSI fingerprint can still reveal something about
the local radio environment if compared with outside data. Product copy and
documentation should avoid promising anonymity.

## Open Questions

1. Should Last Scan and Observed At be hidden in Privacy Mode?
   Initial direction: keep Last Scan visible in the app summary, but redact
   per-row observed timestamps in future raw exports or share-specific exports.
2. Should users be able to search while Privacy Mode is active?
   Initial direction: clear and disable identifier text search in the first
   implementation, then consider alias search later.

## External References

- Apple Developer Documentation: SwiftUI `privacySensitive(_:)`
- Apple Developer Documentation: SwiftUI `redacted(reason:)`
- Apple Developer Documentation: SwiftUI `RedactionReasons.privacy`
- Apple Developer Documentation: OSLogPrivacy
- Apple Developer Documentation: `NSWindow.SharingType.none`
