# Native Analysis Surface Rendering

## Metadata

- **ID**: ADR-esxfh
- **Type**: Architecture Decision Record
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: N/A - Not yet assigned
- **Status**: Accepted
- **Date**: 2026-05-16

## Links

- **Analysis**: [AN-e3s2i](../analysis/AN-e3s2i-target-ui-ux-gap-analysis.md)
- **Requirements**: [FR-cf9il](../requirements/FR-cf9il-target-ui-analysis-surface.md), [NFR-ubj4m](../requirements/NFR-ubj4m-visual-verification-confidence.md)
- **Related ADRs**: [ADR-ifyc8](ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-smuj7](../tasks/T-smuj7-improve-analysis-surface/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

ADR-ifyc8 chose native SwiftUI, CoreWLAN, CoreLocation, and Swift Charts for
BeaconTrace. AN-e3s2i adds a product-level target: the app must approach the
author's target Wi-Fi analyzer UI while remaining a native macOS application.

The target UI demonstrates useful affordances, including signal-quality bars,
channel-overlap visualization, connected AP emphasis, sortable tabular data,
and dashboard hierarchy. Some implementation details are inappropriate for
BeaconTrace, including CDN charting and browser-console diagnostics.

## Decision

BeaconTrace will adapt the target UI behavior as a native macOS analysis
surface rather than copying the web implementation.

The implementation approach is:

1. Keep SwiftUI as the primary UI layer.
2. Keep Swift Charts for conventional signal ranking and summary charts.
3. Use Swift Charts range-capable marks first for channel occupancy because
   `BarMark(xStart:xEnd:y:height:stacking:)` can represent a bounded channel
   interval while preserving native axes, legends, accessibility, and scale
   behavior.
4. Allow a focused SwiftUI Canvas view for channel-overlap rendering only if
   range marks and axis customization cannot express center channel, width,
   overlap, and strength clearly enough.
5. Introduce chart-ready value models and signal-quality calculations in pure,
   testable code.
6. Keep global filters in the sidebar, but use clearly labeled panel-local band
   controls where the user needs to inspect chart or table perspectives
   independently.
7. Use native table, buttons, segmented controls, badges, and macOS visual
   hierarchy instead of web-dashboard styling.

This follows the Swift Charts guidance that charts are composed from marks,
scales, axes, legends, and plot areas. Axis domains and marks should be
customized where doing so makes the data clearer, rather than relying on default
axes when Wi-Fi channels require stable domain semantics.

Channel occupancy in the first loop is an estimated occupancy interval derived
from primary channel and width. It is not a regulatory-accurate RF spectral
model unless later work adds explicit center, lower, and upper frequency
metadata.

## Consequences

| Consequence | Handling |
| --- | --- |
| More UI state exists than in the initial implementation | Model panel-local view state separately from global scan filters. |
| Canvas may be needed for channel shapes | Keep Canvas isolated to a rendering view with tested input models. |
| Visual regressions are possible | NFR-ubj4m requires repeated build, run, and visual inspection. |
| The target UI is a behavioral reference, not a dependency | No runtime web dependencies are introduced. |
| Swift Charts defaults may be too generic for Wi-Fi channels | Configure domains, axes, grid lines, plot area, and range marks explicitly. |

## Rejected Alternatives

| Alternative | Reason rejected |
| --- | --- |
| Embed the target UI in a web view | Violates the native architecture and complicates privacy, distribution, and supply-chain posture. |
| Add Chart.js or another charting library | Conflicts with the zero third-party runtime dependency direction from ADR-ifyc8. |
| Keep the current chart blocks and only resize them | Does not satisfy the channel-overlap understanding required by FR-cf9il. |
| Use only a table and remove charts | A Wi-Fi analyzer needs visual channel and signal interpretation, not just raw data. |

## Implementation Contract

1. SwiftUI views must not call CoreWLAN, CoreLocation, or scan services.
2. Chart preparation must be deterministic and testable without Wi-Fi hardware.
3. Rendering must tolerate hidden SSIDs, duplicate SSIDs, missing BSSID, missing
   width, weak RSSI, and empty scan results.
4. Connected AP highlighting must be derived from the domain model, not from
   string matching in views.
5. Any custom drawing must preserve accessibility through adjacent labels,
   table values, or summary text.
6. Any Swift Charts implementation must set stable domains for RSSI and channel
   axes where comparison across scans depends on a fixed scale.
7. Panel-local state may persist only nonsensitive enum-like view choices such
   as band. Selected network, SSID/BSSID search text, snapshots, and
   identifier-derived highlight state remain memory-only.
8. Debug, visual-comparison, and test output must not print raw SSID/BSSID or
   per-network row payloads.

## External References

- Apple Developer Documentation: Swift Charts `BarMark(xStart:xEnd:y:height:stacking:)`
- Apple Developer Documentation: Customizing axes in Swift Charts
- Apple WWDC22: Swift Charts - Raise the bar
