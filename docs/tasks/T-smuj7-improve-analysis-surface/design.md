# Improve Analysis Surface

## Metadata

- **ID**: T-smuj7
- **Type**: Task Design
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: N/A - Not yet assigned
- **Status**: Completed
- **Date**: 2026-05-16

## Links

- **Analysis**: [AN-e3s2i](../../analysis/AN-e3s2i-target-ui-ux-gap-analysis.md)
- **Requirements**: [FR-cf9il](../../requirements/FR-cf9il-target-ui-analysis-surface.md), [NFR-ubj4m](../../requirements/NFR-ubj4m-visual-verification-confidence.md)
- **Related ADRs**: [ADR-esxfh](../../adr/ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-smuj7 plan](plan.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Objective

Improve BeaconTrace from a scanner-backed prototype into a readable native
Wi-Fi analysis surface that approaches the author's target UI while preserving
the native architecture from ADR-ifyc8 and ADR-esxfh.

## Proposed Design

The task introduces a small analysis presentation layer between raw
`WiFiNetwork` values and SwiftUI rendering.

```text
WiFiNetwork
  -> SignalQuality
  -> SignalRowModel
  -> ChannelOccupancyModel
  -> SwiftUI chart/table views
```

### Signal Quality

Create shared pure logic for converting RSSI to a clamped quality percentage
and qualitative category.

The initial mapping should be simple and deterministic:

- `-90 dBm` or weaker: `0%`
- `-40 dBm` or stronger: `100%`
- Linear interpolation between those values

Views can use the quality category for color, but exact RSSI remains visible.

### Chart Layout

Replace the current chart HStack behavior with a layout that guarantees each
analysis panel owns its own drawing area.

The minimum acceptable design is:

1. Bounded panels with stable minimum heights.
2. No chart marks escaping into neighboring panels.
3. Labels that truncate or wrap intentionally instead of overlapping chart
   marks.
4. A readable fallback when no scan data matches the active view.

Swift Charts implementation notes:

- Use fixed RSSI domains for signal comparisons, such as `-90 ... -40` or the
  wider existing `-100 ... -20` range when preserving weak-signal context.
- Use explicit axis marks for Wi-Fi channels so important 2.4 GHz, 5 GHz, and
  6 GHz channel positions remain interpretable.
- Use chart plot styling or containing layout to give each plot a bounded
  drawing area.

### Channel Occupancy

Represent channel occupancy as a band-specific overlap surface. The input model
should include:

- display name
- band
- primary channel
- width in MHz, with a safe default if missing
- RSSI
- signal quality
- connected state

The first loop renders an estimated occupancy interval from primary channel and
width. It does not claim regulatory-accurate spectral shape. Later work can add
frequency-derived center/lower/upper metadata if the estimated interval is not
good enough.

The rendering must start with Swift Charts range marks because
`BarMark(xStart:xEnd:y:height:stacking:)` can represent each network's occupied
channel interval. If range marks cannot express overlap cleanly enough, use a
contained SwiftUI Canvas view backed by the same model and preserve labels,
legends, and accessibility in adjacent SwiftUI content.

### Table

Enhance the table rows so exact data remains visible while scannability
improves:

- Add a compact signal-quality indicator.
- Use real `Table` selection where selection exists; otherwise use a connected
  badge/status column and accessible row content, not custom selection-colored
  row backgrounds.
- Render security as a compact badge-like label.
- Keep exact RSSI, band, channel, width, and BSSID columns available.
- Preserve sorting by RSSI, band, channel, width, security, and connected state.

### Interaction State

Use the existing sidebar filters as global filters. Add panel-local band state
only where the view needs a different perspective. State must remain explicit in
labels so the user can tell whether a control affects the whole app or a single
panel.

Selection and cross-highlighting are lower priority than readability. Add them
after the static charts and table are stable. Selected network, SSID/BSSID
search text, and identifier-derived highlight state must remain memory-only.

Use separate `View` structs for panels, cells, badges, and states. Keep
presentation calculations in testable model or view-model types.

## Test Design

Add deterministic tests for:

1. RSSI to signal-quality conversion.
2. Chart model ordering and strongest-network selection.
3. Channel occupancy input modeling for 2.4 GHz, 5 GHz, hidden SSIDs, missing
   widths, and connected APs.
4. Empty-state model output.
5. Scanning, stale, and failed-state presentation models.

Runtime verification must follow NFR-ubj4m.

## Implementation Notes

The completed implementation keeps the analysis surface native and uses Swift
Charts range bars for both signal strength and estimated channel occupancy.
The first improvement loop deliberately uses interval bars instead of spectral
curves because they are readable, bounded, accessible, and directly supported
by Swift Charts.

The table remains a SwiftUI `Table`, with explicit sort values supplied by
`SignalRowModel` so column headers still reorder exact table data after the row
redesign. The connected AP is shown in summary, charts, and table rows, while
selected-network cross-highlighting remains a later enhancement because static
readability now meets the first-loop requirement.

## Commit Traceability

Implementation commits for this task should reference:

- `Implements: FR-cf9il`
- `Verifies: NFR-ubj4m`
- `Related ADR: ADR-esxfh`
- `Task: T-smuj7`

## External References

- Apple Developer Documentation: Swift Charts `BarMark(xStart:xEnd:y:height:stacking:)`
- Apple Developer Documentation: Customizing axes in Swift Charts
- Apple WWDC22: Swift Charts - Raise the bar
