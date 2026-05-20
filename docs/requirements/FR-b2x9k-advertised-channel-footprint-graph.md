# Advertised Channel Footprint Graph

## Metadata

- **ID**: FR-b2x9k
- **Type**: Functional Requirement
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Proposed
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-h8q4v](../analysis/AN-h8q4v-advertised-channel-footprint-graph-analysis.md), [AN-n42fv](../analysis/AN-n42fv-wifi-channel-frequency-modeling.md), [AN-e3s2i](../analysis/AN-e3s2i-target-ui-ux-gap-analysis.md)
- **Requirements**: [FR-54hux](FR-54hux-wifi-channel-frequency-model.md), [FR-q6v8n](FR-q6v8n-channel-footprint-copy-and-help.md), [FR-cf9il](FR-cf9il-target-ui-analysis-surface.md), [FR-q9x2p](FR-q9x2p-privacy-mode-sensitive-display-redaction.md), [NFR-ubj4m](NFR-ubj4m-visual-verification-confidence.md)
- **Related ADRs**: [ADR-r6m3q](../adr/ADR-r6m3q-advertised-footprint-rendering-semantics.md), [ADR-c9d2f](../adr/ADR-c9d2f-non-spectrum-footprint-language.md), [ADR-1ovcg](../adr/ADR-1ovcg-frequency-first-channel-model.md), [ADR-esxfh](../adr/ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-p5w7d](../tasks/T-p5w7d-advertised-channel-footprint-graph/design.md), [T-w8n4f](../tasks/T-w8n4f-channel-footprint-copy-and-help/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

BeaconTrace needs a graph that helps users compare nearby AP/BSS channel width,
overlap, primary channel, and signal strength. The graph is based on scan
metadata from CoreWLAN and parsed information elements. It is not a spectrum
analyzer and must not be described as live RF power, traffic, channel
utilization, or congestion.

FR-54hux defines the frequency-first model needed to calculate MHz bounds.
This requirement defines the user-visible graph behavior that consumes those
normalized segments.

## Source Prompt Trace

- **Source prompt ID**: `prompt-2026-05-20-channel-footprint-graph`
- **Source**: User-provided prompt in this Codex work session.
- **Prompt family**: Graph implementation behavior.
- **Companion prompt family**: Copy and help text in
  [FR-q6v8n](FR-q6v8n-channel-footprint-copy-and-help.md).

## Functional Scope

BeaconTrace must provide:

1. A user-facing channel-footprint graph for nearby BSSs.
2. MHz-based internal x coordinates with channel-number labels on the visible
   axis.
3. Separate display for 2.4 GHz, 5 GHz, and 6 GHz through tabs, sections, or an
   equivalently clear band control.
4. RSSI dBm as the y-axis value, clamped to a documented display range.
5. Advertised channel width or explicit advertised channel segments as the shape
   width.
6. Trapezoid rendering as the default schematic shape.
7. Optional mountain rendering only when the UI clearly describes it as a
   schematic readability mode.
8. Primary 20 MHz channel emphasis within the wider segment when known.
9. Separate shapes for non-contiguous operation such as 80+80 MHz.
10. Visual indication of known punctured 20 MHz subchannels.
11. Overlap handling through opacity, z-order, and selection/connected/strong
    signal emphasis while Privacy Mode is inactive.
12. Tooltips or equivalent details that explain source, uncertainty, and the
    difference between advertised footprint and live spectrum.
13. Privacy Mode behavior that neutralizes connected-state visual, ordering,
    tooltip, accessibility, legend, copy/export, screenshot, log, and debug
    bundle signals for individual graph entities.
14. Keyboard-accessible non-hover detail access for graph entities, including
    stable focus order and visible focus treatment.

## Required Graph Inputs

The graph must consume normalized graph entities, not raw CoreWLAN objects:

| Field | Requirement |
| --- | --- |
| BSS identity | BSSID when available, otherwise scan-local identity. SSID alone is not a graph key. |
| Display SSID | Privacy-safe display value, optional when hidden or unavailable. |
| Display BSSID | Privacy-safe display value. |
| Band | 2.4 GHz, 5 GHz, 6 GHz, or unknown. Unknown-band entities do not render into a band graph. |
| Primary channel | Channel-number label for the primary 20 MHz channel when known. |
| Primary center MHz | MHz value used to position the primary-channel marker when known. |
| Segments | One or more MHz-domain advertised footprint segments. |
| Segment left/right MHz | Authoritative x bounds. |
| Segment width MHz | 20, 40, 80, 160, 320, or parsed segment width. |
| Punctured state | Per-20 MHz subsegment state when known. |
| RSSI dBm | Y value and optional color/opacity input. |
| Security summary | Tooltip/details value. |
| Data source | CoreWLAN, CoreWLAN information elements, explicitly sourced beacon/probe IEs, or derived. |
| Uncertainty | Unknown width, ambiguous wide center, invalid channel, not exposed by API, or none. |

## Calculation and Rendering Rules

1. The visible x-axis may say "Channel" or "Wi-Fi Channel", but pixel positions
   are calculated from MHz.
2. Channel labels are placed at known channel center frequencies for the
   selected band.
3. 2.4 GHz channels must not be laid out as evenly independent categories from
   channel 1 through 13; their 5 MHz spacing and 20 MHz width must be visible in
   the overlap geometry.
4. For a segment with known wide center and width:
   `leftMHz = wideCenterMHz - widthMHz / 2` and
   `rightMHz = wideCenterMHz + widthMHz / 2`.
5. Explicit segment bounds from parsed operation data override scalar width
   inference after validation.
6. If wide center is unknown and cannot be safely derived, render only the
   primary 20 MHz segment or show an unknown-width state.
7. Never center a 40, 80, 160, or 320 MHz shape on the primary 20 MHz center
   unless the primary center is also the proven wide center for that exact
   segment.
8. RSSI controls height. Stronger signals, such as -40 dBm, appear higher than
   weaker signals, such as -80 dBm.
9. RSSI values outside the chart domain are clamped for rendering while the raw
   dBm value remains available in details.
10. Graph overlap does not by itself mean traffic or congestion.
11. Channel utilization, when available, must be displayed as a separate metric
    or badge and not as this graph's height or width.
12. This requirement depends on FR-54hux identity and segment work. The graph
    must not be implemented from the current scalar-only `ChannelInfo.block`
    approximation if doing so would discard missing-BSSID identity, 80+80
    segments, puncturing state, unknown-state provenance, or safe MHz bounds.

## Default Trapezoid Shape

The default graph shape must be a schematic trapezoid:

1. The bottom edge spans the full segment from left MHz to right MHz.
2. The top edge is shorter than the bottom edge and centered within the same
   segment.
3. The height corresponds to clamped RSSI.
4. The shape's fill and stroke must make overlap readable with multiple BSSs.
5. The connected BSS, selected BSS, and strongest BSSs may be emphasized without
   hiding weaker overlapping BSSs while Privacy Mode is inactive.
6. The primary 20 MHz segment must be highlighted when known.
7. Punctured 20 MHz subsegments must be displayed as holes, reduced opacity, or
   hatching when known.
8. Selected, primary, punctured, unknown, and focused states must not depend on
   color alone. Use redundant cues such as stroke style, hatch pattern, shape,
   annotation, focus ring, or accessible text.

## Accessibility Requirements

If the graph uses Canvas or another custom drawing layer, BeaconTrace must
provide accessible SwiftUI content outside the raw drawing layer:

1. One keyboard-reachable item per graph entity or per segment, depending on
   the implemented selection model.
2. Stable focus order that follows the visible band and graph ordering.
3. Visible focus indication.
4. Accessible name, value, description, and hint that use footprint
   terminology.
5. Details that are available without hover.
6. Keyboard-only and VoiceOver validation for at least one fixture flow.
   Accessibility Inspector may be used as supplemental static-tree validation,
   but it is not a replacement for VoiceOver interaction validation.
7. Privacy Mode validation proving connected-state emphasis and raw identifiers
   are not exposed through accessibility output.

## Optional Mountain Shape

If BeaconTrace keeps or adds a mountain display mode:

1. The base still spans the exact MHz segment bounds.
2. The peak may be near the segment center or primary channel depending on the
   selected model, but the UI must not describe it as measured RF distribution.
3. The mode must be named and documented as schematic.
4. It must not be the only way to view puncturing or non-contiguous segments if
   those details are available.

## Acceptance Criteria

1. The graph title uses "Channel Footprint" or "Channel Width and Signal
   Strength", not "Channel Occupancy".
2. The x-axis label uses "Channel" or "Wi-Fi Channel" while the model and tests
   prove MHz-based positioning.
3. The y-axis label uses "RSSI dBm", "Signal Strength dBm", or equivalent copy
   that does not imply utilization.
4. 2.4 GHz, 5 GHz, and 6 GHz BSSs are separated by tabs, sections, or a clearly
   labeled band control.
5. A 5 GHz primary channel 36 / 80 MHz BSS renders from 5170 MHz through
   5250 MHz, with primary channel 36 highlighted at 5180 MHz.
6. The same 5 GHz primary channel 36 / 80 MHz BSS does not render an 80 MHz
   shape centered at 5180 MHz.
7. A 2.4 GHz channel 1, 6, and 11 fixture shows overlap based on MHz ranges,
   not equal independent category slots.
8. A known 80+80 MHz input renders as two separate 80 MHz shapes.
9. A known punctured 80 MHz input visually distinguishes the punctured 20 MHz
   subsegment.
10. A missing or ambiguous wide center does not produce a fake wide shape.
11. A BSS with unknown width but known primary channel renders primary-only or
    exposes an unknown-width state.
12. RSSI display clamps extreme values for chart readability while retaining the
    exact dBm value in details.
13. Tooltips/details include SSID, BSSID, band, primary channel, primary center
    frequency, advertised width, wide center when known, RSSI, security, data
    source, and a note that this is an advertised footprint, not live spectrum.
14. Accessibility strings avoid "occupancy", "utilization", "traffic", and
    "congestion" unless they refer to a separate utilization metric.
15. Privacy mode continues to hide raw SSID and BSSID in labels, legends,
    tooltips, accessibility output, copy/export output, future PNG/image export,
    share attachments, debug bundles, diagnostics, and visual verification logs.
16. Unit tests cover graph model generation without requiring live Wi-Fi
    hardware.
17. Visual verification uses fixture data and checks dense overlap, connected
    BSS emphasis, and at least one unknown-width state.
18. Privacy Mode tests prove the connected network is not uniquely identified
    by graph color, symbol, stroke, line width, z-order, legend priority,
    tooltip, accessibility value, copy/export value, or screenshot-visible
    badge.
19. Keyboard-only and VoiceOver validation prove graph details are reachable
    without hover. Accessibility Inspector validation may supplement this by
    checking the static accessibility tree.
20. Fixture data includes explicit 80+80 and punctured examples, or the visual
    verification plan marks those cases as blocked until parsed fixture data is
    available.

## Non-Goals

| Non-goal | Reason |
| --- | --- |
| Real-time spectrum analysis | CoreWLAN scan metadata does not provide measured power distribution across frequency. |
| Traffic or congestion scoring from this graph alone | RSSI, AP count, and advertised width are not channel busy time. |
| Private Wi-Fi APIs or packet capture | The current app scope is public CoreWLAN plus safe parsing of available information elements. |
| Perfect Wi-Fi 7 support from CoreWLAN scalar fields | Current public `CWChannelWidth` does not expose 320 MHz or puncturing cases. |
| SSID-level grouping | Multi-AP deployments can share SSID while differing by BSSID, channel, width, and RSSI. |

## Implementation Notes

- This requirement intentionally renames the user-facing concept before or
  during the implementation that replaces `ChannelOccupancyModel`.
- Existing internal names may be migrated incrementally, but new public copy,
  accessibility strings, and documentation should use footprint terminology.
- Canvas is acceptable for trapezoid rendering if the implementation supplies
  separate accessible SwiftUI elements and tested hit targets.
- Swift Charts remains acceptable for optional function/mountain rendering.
- Use symbol-based string catalog keys for all new user-facing strings.
- Keep graph preparation in `BeaconTraceCore`; SwiftUI views should consume a
  normalized graph model.

## External References

- Apple Developer Documentation: `CWNetwork` -
  https://developer.apple.com/documentation/corewlan/cwnetwork
- Apple Developer Documentation: `CWChannel` -
  https://developer.apple.com/documentation/corewlan/cwchannel
- Apple Developer Documentation: `CWChannelWidth` -
  https://developer.apple.com/documentation/corewlan/cwchannelwidth
- Apple Developer Documentation: Swift Charts `AreaPlot` -
  https://developer.apple.com/documentation/charts/areaplot
- Apple Developer Documentation: SwiftUI `Canvas` -
  https://developer.apple.com/documentation/swiftui/canvas
- Wi-Fi Alliance: Wi-Fi CERTIFIED 7 announcement -
  https://www.globenewswire.com/news-release/2024/01/08/2805409/0/en/Wi-Fi-Alliance-introduces-Wi-Fi-CERTIFIED-7.html
- Rohde & Schwarz white paper hosted by IEEE Denver: IEEE 802.11be technology
  introduction -
  https://ieee-denver.org/wp-content/uploads/sites/23/2022/06/IEEE-802-11be-technology-introduction_wp_en_3683-4026-52_v0100.pdf
