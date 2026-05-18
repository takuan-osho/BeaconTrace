# Privacy Mode Display Redaction

## Metadata

- **ID**: ADR-h4s9a
- **Type**: Architecture Decision Record
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Privacy reviewer, macOS SwiftUI reviewer, QA reviewer, accessibility reviewer
- **Status**: Accepted
- **Date**: 2026-05-18

## Links

- **Analysis**: [AN-u7n4q](../analysis/AN-u7n4q-privacy-mode-sharing-analysis.md)
- **Requirements**: [FR-q9x2p](../requirements/FR-q9x2p-privacy-mode-sensitive-display-redaction.md), [NFR-6m3kd](../requirements/NFR-6m3kd-privacy-mode-leakage-resistance.md)
- **Related ADRs**: [ADR-ifyc8](ADR-ifyc8-native-macos-wifi-analyzer-architecture.md), [ADR-esxfh](ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-p8r2v](../tasks/T-p8r2v-privacy-mode-redaction/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

BeaconTrace intentionally shows real Wi-Fi measurements, but SSID and BSSID can
identify places, nearby devices, or the user's current connection. Users need a
mode for sharing real analysis while protecting these identifiers.

Apple provides SwiftUI redaction and privacy-sensitive modifiers, and OSLog
provides privacy controls for logs. These APIs are useful, but BeaconTrace also
needs deterministic chart labels, table values, accessibility text, and export
behavior that do not reveal source string length or address prefixes.

## Decision

BeaconTrace will implement Privacy Mode as presentation-model display redaction.

The app will keep raw `WiFiNetwork` values local and memory-only. A privacy
display context will derive safe labels and connected-state display behavior
for `SignalRowModel`, `ChannelOccupancyModel`, and related view models. SwiftUI
views will render those safe fields instead of reading raw SSID/BSSID values
directly when Privacy Mode is active.

Privacy Mode will be explicit and user-controlled. The app will not rely on
macOS window capture blocking or automatic screen-recording detection as the
primary privacy boundary.

The mode choice may persist as a nonsensitive boolean user preference. Alias
maps, raw search text, selected BSSID, scan snapshots, and scan history must not
be persisted as part of Privacy Mode.

## Rationale

Presentation-model redaction preserves the existing scanner, filtering,
deduplication, and analysis pipeline while centralizing display safety in the
layer already consumed by tables and charts.

This choice avoids mutating raw scan snapshots, so disabling Privacy Mode can
restore normal local analysis immediately. It also gives tests a small,
deterministic surface: given fixture networks and a privacy mode, presentation
models must not contain raw identifiers.

Capture blocking is rejected because macOS does not provide a reliable
general-purpose window privacy shield for this use case. AppKit documents
`NSWindow.SharingType.none` as a legacy value and says not to use it to hide or
omit content from capture.

SwiftUI redaction is accepted only as a secondary defense. Skeleton redaction
can still preserve layout hints and does not automatically protect chart axis
labels, hidden accessibility text, or tooltips.

## Consequences

Positive:

- Sensitive display behavior is testable without Wi-Fi hardware.
- Raw scan data remains available for local analysis while still avoiding
  persistence.
- The UI can preserve real RSSI, channel, band, width, and security values.
- Future export and screenshot workflows can reuse the same privacy context.

Negative:

- Views that bypass presentation models must be audited and may need refactoring.
- Connected AP highlighting becomes less informative in Privacy Mode.
- Aliases reset at snapshot or app-session boundaries, so users should not rely
  on aliases as long-term identifiers across scans.

## Implementation Rules

1. Add a small privacy display type to the core or app presentation layer.
2. Construct one `PrivacyDisplayContext` per scan snapshot before filtering,
   table modeling, chart modeling, or legend modeling.
3. Generate aliases that are stable within the current rendered snapshot but do
   not encode source string length or BSSID prefixes.
4. Treat BSSID display as a fixed protected token in Privacy Mode.
5. Do not persist alias maps that contain raw SSID or BSSID values.
6. Raw `NetworkObservationID.value` and `description` may remain private
   non-rendered identity only. They must not be rendered, copied, exported,
   logged, described in accessibility output, or used in screenshots.
7. Clear raw identifier search text when enabling Privacy Mode from either the
   toolbar or Settings.
8. Remove all row-level and series-level connected indicators in Privacy Mode,
   including badges, columns, sort keys, connected-first ordering,
   connected-specific color, symbol, line width, legend priority, accessibility
   values, help text, copy output, and CSV values.
9. Privacy Mode sorting, tie-breaks, `TableColumn(value:)`, legend ordering,
   and search must use safe aliases or non-identifier radio metrics.
10. Copy and export actions must use privacy-mode presentation values or be
   disabled while Privacy Mode is active.
11. Use `.privacySensitive()` where it reinforces intent, but do not depend on
   it as the only redaction mechanism.
12. Keep OSLog privacy markers and avoid per-network raw logs.
13. Add new strings through `Localizable.xcstrings` and
    `LocalizedStringResource` symbols, including Japanese translations.

## Alternatives Considered

| Alternative | Decision | Reason |
| --- | --- | --- |
| SwiftUI redaction modifiers only | Rejected as primary approach | Does not reliably protect chart labels, tooltips, accessibility text, or string length. |
| Mutate `WiFiNetwork` snapshots | Rejected | Breaks local analysis semantics and makes mode toggling destructive or duplicative. |
| Window capture blocking | Rejected | Not reliable for macOS sharing workflows and not recommended by AppKit docs for this purpose. |
| Fixture-only sharing mode | Rejected | Users explicitly need to share real signal/channel information from their environment. |

## Validation

The first implementation must pass:

1. Presentation-model privacy tests with sentinel SSID/BSSID values.
2. Accessibility and tooltip privacy tests or targeted inspection.
3. Existing scan, filtering, settings, localization, and CSV export tests.
4. Fixture runtime verification through `./script/build_and_run.sh --verify-fixture`.
5. Visual inspection that Privacy Mode hides identifiers while preserving
   analysis values.
6. Static review of all copy, export, OSLog, tooltip, and accessibility paths.
7. Verification that Settings-window toggles clear visible search text.

## External References

- Apple Developer Documentation: SwiftUI `privacySensitive(_:)`
- Apple Developer Documentation: SwiftUI `redacted(reason:)`
- Apple Developer Documentation: SwiftUI `RedactionReasons.privacy`
- Apple Developer Documentation: OSLogPrivacy
- Apple Developer Documentation: `NSWindow.SharingType.none`
