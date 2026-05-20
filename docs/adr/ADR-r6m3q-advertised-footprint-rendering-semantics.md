# Advertised Footprint Rendering Semantics

## Metadata

- **ID**: ADR-r6m3q
- **Type**: Architecture Decision Record
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Proposed
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-h8q4v](../analysis/AN-h8q4v-advertised-channel-footprint-graph-analysis.md)
- **Requirements**: [FR-b2x9k](../requirements/FR-b2x9k-advertised-channel-footprint-graph.md), [FR-q6v8n](../requirements/FR-q6v8n-channel-footprint-copy-and-help.md), [FR-54hux](../requirements/FR-54hux-wifi-channel-frequency-model.md), [FR-q9x2p](../requirements/FR-q9x2p-privacy-mode-sensitive-display-redaction.md), [FR-cf9il](../requirements/FR-cf9il-target-ui-analysis-surface.md)
- **Related ADRs**: [ADR-c9d2f](ADR-c9d2f-non-spectrum-footprint-language.md), [ADR-1ovcg](ADR-1ovcg-frequency-first-channel-model.md), [ADR-esxfh](ADR-esxfh-native-analysis-surface-rendering.md), [ADR-ifyc8](ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-p5w7d](../tasks/T-p5w7d-advertised-channel-footprint-graph/design.md), [T-w8n4f](../tasks/T-w8n4f-channel-footprint-copy-and-help/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

BeaconTrace currently has a chart named "Channel Occupancy" that uses raised
curves over channel-number coordinates. The next graph needs stricter semantics:
it shows an advertised channel footprint derived from scan metadata and
information elements, with RSSI used for height. It does not show live spectrum,
channel utilization, traffic, or congestion.

FR-54hux and ADR-1ovcg already decide that MHz coordinates are canonical for
channel modeling. FR-b2x9k decides the graph behavior. This ADR records the
rendering and terminology decisions so implementation work does not drift back
to spectrum-like or utilization-like claims.

## Decision

BeaconTrace will render the advertised channel-footprint graph as a schematic
range visualization, defaulting to trapezoids.

The decision has these parts:

1. User-facing names use "Channel Footprint" or "Channel Width and Signal
   Strength".
2. "Channel Occupancy" is deprecated for this graph because it can be confused
   with channel utilization.
3. The graph consumes MHz-domain normalized segments from BeaconTraceCore.
4. Channel numbers are labels, not graph categories.
5. Trapezoids are the default shape because they communicate range plus signal
   strength without implying a measured spectrum curve.
6. Mountain or raised-curve rendering is optional and must be labeled as
   schematic when exposed.
7. 80+80 MHz and other non-contiguous operation render as separate shapes.
8. Known punctured 20 MHz subchannels render as holes, hatching, or reduced
   opacity.
9. Canvas may be used for trapezoids and puncturing if the implementation
   provides separate accessibility and hit-testing support.
10. Swift Charts may remain for signal ranking and optional mountain-style
    function plots.
11. Privacy Mode neutralizes per-entity connected-state emphasis and ordering in
    the footprint graph, matching FR-q9x2p.

## Consequences

| Consequence | Handling |
| --- | --- |
| Existing UI strings need migration | Replace public "occupancy" copy with "footprint" copy through string catalog keys. |
| Existing model names may lag copy | Allow internal compatibility wrappers, but new public API and docs should use footprint semantics. |
| Trapezoids may require Canvas or custom paths | Keep drawing isolated from model generation and cover it with fixture visual verification. |
| Canvas lacks per-element accessibility | Provide accessible overlays, lists, or separate SwiftUI elements for each graph entity. |
| Dense overlaps can become hard to read | Use opacity, z-order, connected/selected emphasis, and optional detail selection. |
| Mountain curves are visually familiar but potentially misleading | Treat them as optional schematic mode and avoid physical-spectrum language. |
| Privacy Mode conflicts with connected emphasis | Disable connected-specific graph signals for individual entities while Privacy Mode is active. |

## Rejected Alternatives

| Alternative | Reason rejected |
| --- | --- |
| Keep "Channel Occupancy" as the public graph name | It invites confusion with channel utilization and congestion. |
| Use channel numbers as equally spaced categories | Misrepresents 2.4 GHz overlap and wide-channel placement. |
| Center wide shapes on the primary channel | Incorrect for common 5 GHz and 6 GHz wide-channel blocks. |
| Default to mountain curves | Curves look more like RF spectra than trapezoids and require stronger explanatory copy. |
| Merge same-SSID networks for graph simplicity | Multiple BSSs can share SSID while differing by BSSID, RSSI, channel, and width. |
| Infer missing 320 MHz, 80+80, or puncturing details from scalar width | Current public CoreWLAN scalar width does not expose those details. |

## Implementation Contract

1. All graph x positions are computed from MHz values.
2. Axis labels may show channels only after mapping channel labels to MHz
   positions for the selected band.
3. The default chart title and accessibility title avoid "occupancy".
4. The graph model contains explicit uncertainty values for unknown width,
   ambiguous wide center, and values not exposed by API.
5. The renderer never bridges non-contiguous segments with a continuous shape.
6. The renderer never draws a wide segment centered on the primary channel
   unless that center is explicitly the segment center.
7. The renderer can emphasize primary 20 MHz, selected BSS, strong RSSI, and
   connected BSS while Privacy Mode is inactive, without hiding the rest of the
   data.
8. Tooltips and accessibility summaries state that the shape is an advertised
   footprint, not a live spectrum view.
9. Channel utilization, if parsed later, is modeled and rendered separately.
10. Privacy-mode display policy applies to graph labels, hover details,
    accessibility, screenshots, exports, and logs.
11. Implementation commits reference `FR-b2x9k` and `ADR-r6m3q`.
12. Canvas implementations provide keyboard-reachable detail items, stable focus
    order, visible focus, accessible names/values/descriptions/hints, and
    non-hover detail access.
13. Selected, primary, punctured, unknown, and focused states use redundant
    non-color-only cues.

## External References

- Apple Developer Documentation: SwiftUI `Canvas` -
  https://developer.apple.com/documentation/swiftui/canvas
- Apple Developer Documentation: Swift Charts `AreaPlot` -
  https://developer.apple.com/documentation/charts/areaplot
- Apple Developer Documentation: `CWChannelWidth` -
  https://developer.apple.com/documentation/corewlan/cwchannelwidth
