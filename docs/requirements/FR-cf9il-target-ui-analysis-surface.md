# Target UI Analysis Surface

## Metadata

- **ID**: FR-cf9il
- **Type**: Functional Requirement
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: N/A - Not yet assigned
- **Status**: Accepted
- **Date**: 2026-05-16

## Links

- **Analysis**: [AN-e3s2i](../analysis/AN-e3s2i-target-ui-ux-gap-analysis.md)
- **Requirements**: [FR-5nsmh](FR-5nsmh-native-macos-wifi-analyzer-spec.md), [NFR-ubj4m](NFR-ubj4m-visual-verification-confidence.md)
- **Related ADRs**: [ADR-esxfh](../adr/ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-smuj7](../tasks/T-smuj7-improve-analysis-surface/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

The initial BeaconTrace implementation can scan networks and render summary
metrics, charts, filters, and a table. Analysis AN-e3s2i shows that the app does
not yet behave like the author's target Wi-Fi analyzer UI because the analysis
surface is difficult to read under real scan data and lacks several exploratory
affordances.

This requirement formalizes the next product step: BeaconTrace must become an
analysis-first macOS interface that makes nearby Wi-Fi signal quality, channel
overlap, connected access point state, and table data understandable at a
glance.

## Functional Scope

BeaconTrace must provide:

1. A dashboard layout that keeps summary metrics, signal analysis, channel
   analysis, and table rows visually separated at supported window sizes.
2. A signal-strength view that ranks networks, communicates both exact RSSI and
   signal quality, and keeps labels legible.
3. A channel-occupancy view that communicates channel center, channel width,
   band, overlap, and RSSI-derived strength.
4. A network table that shows exact values plus visual encodings for signal
   quality, security, and connected state.
5. A connected access point treatment that is consistent across summary,
   charts, and table.
6. A clear filtering model for global filters and panel-local band views.
7. Table sorting for RSSI, band, channel, width, security, and connected state
   must remain available after row redesign.
8. Selected-network cross-highlighting is a follow-up capability for this
   requirement set. The first implementation loop must not delay P0 chart
   containment or channel-overlap work to add it.

## Acceptance Criteria

1. Chart marks must remain inside their own visual panels with real scan data
   and with representative fixture data.
2. The signal chart must show at least the strongest eight visible networks
   without overlapping the channel chart or table.
3. Signal quality must be derived from RSSI by shared logic and must be used
   consistently by the signal chart and network table.
4. The network table must include a visible signal-quality bar or equivalent
   compact indicator for each row.
5. The connected AP must be visibly distinguishable in the table without relying
   only on a small icon.
6. The connected AP must be visually emphasized in at least one chart and in
   summary context.
7. The channel view must show a band-specific occupancy visualization where
   overlapping networks are readable rather than collapsed into an ambiguous
   block.
8. Band filtering must not make it ambiguous whether the user is changing the
   whole app, a chart, or only the table.
9. A user must be able to identify whether the connected AP's channel is
   crowded, which nearby APs overlap it, and which visible band has fewer
   competing networks without reading every table row.
10. Empty, scanning, stale-data, and failed states must not share the same visual
   treatment as a successful fresh scan.
11. CSV export may remain unchanged unless a later requirement explicitly adds
    signal-quality export.
12. Existing table sorting by RSSI, band, channel, width, security, and
    connected state must remain available after table row redesign.

## Non-Goals

| Non-goal | Reason |
| --- | --- |
| Copying the target UI pixel-for-pixel | BeaconTrace is a native macOS app and should follow macOS interaction idioms. |
| Adding Chart.js, Electron, or a web view | ADR-ifyc8 keeps the runtime dependency and native app boundary intact. |
| Implementing packet capture or passive sniffing | This requirement concerns scan result visualization only. |
| Building a connection manager | BeaconTrace remains an analyzer, not a Wi-Fi network switcher. |
| Selected-network inspector and cross-highlighting in loop 1 | Static readability and P0 channel analysis must be stabilized first. |

## Implementation Notes

- Prefer Swift Charts for standard signal and tabular summaries.
- Use SwiftUI Canvas only if accurate channel-overlap rendering is clearer and
  more reliable than forcing the shape into Charts.
- Keep chart calculations in testable model or view-model types, not inside
  `body` expressions.
- Use fixture data for repeatable visual and unit verification.
- Panel-local state may persist only nonsensitive enum-like view choices such
  as band. Selected network, SSID/BSSID search text, and identifier-derived
  highlight state must remain memory-only.
- Do not copy target UI console diagnostics. Debug, visual-comparison, and test
  output must not print raw SSID/BSSID or per-network row payloads.

## External References

- N/A - Derived from local analysis AN-e3s2i.
