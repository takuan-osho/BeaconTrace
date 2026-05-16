# Target UI UX Gap Analysis

## Metadata

- **ID**: AN-e3s2i
- **Type**: Analysis
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: N/A - Not yet assigned
- **Status**: Active
- **Date**: 2026-05-16

## Links

- **Analysis**: N/A - This document is the comparison analysis
- **Requirements**: [FR-5nsmh](../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md), [FR-cf9il](../requirements/FR-cf9il-target-ui-analysis-surface.md), [NFR-ubj4m](../requirements/NFR-ubj4m-visual-verification-confidence.md)
- **Related ADRs**: [ADR-ifyc8](../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md), [ADR-esxfh](../adr/ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-4ynzy](../tasks/T-4ynzy-build-native-macos-wifi-analyzer/design.md), [T-smuj7](../tasks/T-smuj7-improve-analysis-surface/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Purpose

Compare the author's target Wi-Fi analyzer UI with the current BeaconTrace
macOS app, then identify the product and UI gaps that must be closed for
BeaconTrace to feel like a useful Wi-Fi analyzer rather than only a
scanner-backed prototype.

## Observation Method

The target UI was inspected through browser automation. The inspection covered:

1. Initial page rendering.
2. Manual scan action.
3. Band tab interaction.
4. Table content and connected-network highlighting.
5. Chart layout and visible analysis affordances.

BeaconTrace was inspected through Computer Use while the app was running from
`dist/BeaconTrace.app`. The observed state included real scan results, authorized
Location Services, active auto scan, sidebar band and security filters, summary
metrics, Swift Charts, and the native table.

## Target UI Findings

The target UI presents an analysis-first dashboard:

| Area | Observed behavior |
| --- | --- |
| Information hierarchy | Controls, last update, summary metrics, charts, then network table are visually separated and easy to scan. |
| Summary metrics | Detected networks, strong signals, and unique channel count are shown as large KPI cards. |
| Signal graph | Networks are ranked by RSSI and colored by signal quality. Band tabs allow the chart to focus on all, 2.4 GHz, 5 GHz, or 6 GHz networks. |
| Channel graph | Channel usage is visualized as overlapping channel-width curves, making congestion and interference easier to understand. |
| Network table | Rows include SSID, BSSID, signal quality percentage bar, RSSI, band, channel, width, security, and CoreWLAN diagnostics. |
| Connected AP | The connected network row is highlighted and marked with a visible badge. |
| Sorting | Sortable table headers provide exploration of RSSI, band, channel, and bandwidth. |
| Scan feedback | Manual scan updates the timestamp and network count, and auto scan is a visible primary control. |

The target UI also has issues that should not be copied directly:

1. It depends on Chart.js from a CDN.
2. Debug logging prints BSSID comparison details to the browser console.
3. Band tab state is independent across signal, channel, and table panels,
   which is useful but can become confusing without clearer visual state.
4. The visual design uses a web dashboard style that should be adapted to a
   native macOS idiom instead of copied literally.

## BeaconTrace Findings

BeaconTrace has the correct native technical foundation:

| Area | Current state |
| --- | --- |
| Scanning | Real CoreWLAN scan results are visible when Location Services is authorized. |
| Native architecture | SwiftUI, CoreWLAN, CoreLocation, Swift Charts, and a SwiftPM app bundle are working. |
| Controls | Manual scan, auto scan, interval stepper, CSV export, search, band filter, and security filter exist. |
| Summary metrics | Network count, connected count, strongest RSSI, and last scan time are visible. |
| Table | SSID, BSSID, RSSI, band, channel, width, security, and connected state are rendered. |
| Connected AP | Connected state is represented, but only with a small icon in the table and green chart color. |

The current product gap is mostly in the analysis surface:

1. The `Strongest Signals` chart can visually overflow into the adjacent
   `Channel Occupancy` panel when real scan data is present.
2. The channel chart shows blocks, but it does not communicate channel overlap,
   channel width, or congestion as clearly as the target UI.
3. The table displays raw values but lacks signal-quality bars, security badges,
   and strong connected-row highlighting.
4. Filtering is global through the sidebar, while the target UI allows chart
   and table panels to be explored independently.
5. There is no selected-network analysis state that links table selection,
   signal chart emphasis, channel chart emphasis, and details.
6. The UI lacks clear empty, scanning, stale-data, and error states at the same
   level of polish as the successful-data state.

## Gap Summary

| Priority | Gap | Product impact |
| --- | --- | --- |
| P0 | Fix chart containment and prevent marks from overlapping adjacent panels. | The current graph can become unreadable, which undermines trust in the analyzer. |
| P0 | Redesign channel occupancy as a band-specific overlap visualization. | Users need to understand channel congestion, not just see raw channel ranges. |
| P1 | Add signal-quality encoding to table and charts. | RSSI values become easier to compare at a glance. |
| P1 | Highlight the connected AP consistently across table, charts, and summaries. | Users can immediately orient the scan around their current connection. |
| P1 | Add panel-local band controls or a clearer equivalent interaction model. | Users can inspect chart and table perspectives without losing context. |
| P2 | Add selected-network detail and cross-highlighting. | The app becomes exploratory rather than a static data dump. |
| P2 | Improve scan state polish. | Manual and automatic scans need clear fresh, scanning, failed, and stale states. |

## Derived Requirement Candidates

These candidate requirements should be formalized as new `FR-xxxxx` documents
before implementation work starts:

1. BeaconTrace must render chart marks within their own panel bounds under real
   scan data and common window sizes.
2. BeaconTrace must show channel occupancy in a way that communicates channel
   width, overlap, band, and RSSI-derived strength.
3. BeaconTrace must show a signal-quality representation in the network table
   and signal chart, while still retaining exact RSSI values.
4. BeaconTrace must visually identify the connected AP across all primary
   analysis surfaces.
5. BeaconTrace must support exploratory filtering or tabbing for signal chart,
   channel chart, and table views without making the global filter state
   ambiguous.
6. BeaconTrace must provide a selected-network detail state that links table
   selection to chart emphasis.

## Implementation Direction

The next implementation task should avoid treating this as a cosmetic restyle.
The work should be split into analysis-facing product behavior:

1. Stabilize the existing chart layout and add snapshot or browser-level visual
   verification for representative scan data.
2. Introduce signal-quality calculation as shared domain logic so table and
   charts use the same scale.
3. Replace or augment `Channel Occupancy` with a channel-overlap visualization
   that can represent center channel, width, and signal strength.
4. Add a table row design that includes signal bars, badges, and connected-row
   emphasis.
5. Add selection and cross-highlighting only after the static layout is
   readable.

## Open Questions

1. Should BeaconTrace copy the target UI's independent panel tabs, or should
   it use a native macOS segmented-control model with clearer state ownership?
   Initial direction: use native segmented controls with explicit panel labels.
2. Should channel-overlap rendering stay in Swift Charts, or is a SwiftUI
   `Canvas`-based custom view now justified by the analysis requirement?
   Initial direction: prefer Swift Charts for range bars and axis semantics;
   use Canvas only if overlap curves remain unreadable after a Charts attempt.
3. What is the minimum supported window size for the analysis dashboard?
4. Should CSV export include signal-quality percentage, or should it remain a
   UI-only derived value?

## External References

- Author target UI observed through the in-app browser
- Local BeaconTrace app: `dist/BeaconTrace.app`
