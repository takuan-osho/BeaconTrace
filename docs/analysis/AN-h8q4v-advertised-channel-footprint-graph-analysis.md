# Advertised Channel Footprint Graph Analysis

## Metadata

- **ID**: AN-h8q4v
- **Type**: Analysis
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Active
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-n42fv](AN-n42fv-wifi-channel-frequency-modeling.md), [AN-e3s2i](AN-e3s2i-target-ui-ux-gap-analysis.md)
- **Requirements**: [FR-b2x9k](../requirements/FR-b2x9k-advertised-channel-footprint-graph.md), [FR-54hux](../requirements/FR-54hux-wifi-channel-frequency-model.md), [FR-cf9il](../requirements/FR-cf9il-target-ui-analysis-surface.md)
- **Related ADRs**: [ADR-r6m3q](../adr/ADR-r6m3q-advertised-footprint-rendering-semantics.md), [ADR-1ovcg](../adr/ADR-1ovcg-frequency-first-channel-model.md), [ADR-esxfh](../adr/ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-p5w7d](../tasks/T-p5w7d-advertised-channel-footprint-graph/design.md), [T-n7fw0](../tasks/T-n7fw0-wifi-channel-frequency-model/design.md), [T-k7p9x](../tasks/T-k7p9x-channel-occupancy-curves/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Purpose

Turn the channel-width graph prompt into a BeaconTrace-specific product and
implementation analysis. The requested graph is a readable schematic of each
nearby BSS's advertised channel footprint, not a spectrum analyzer and not a
measurement of real-time channel utilization.

The key product correction is terminology. Current BeaconTrace code and copy use
"Channel Occupancy" for a chart that is derived from scan metadata. That name is
easy to confuse with channel utilization, which is a busy-time metric. The new
specification should use "Channel Footprint" or "Channel Width and Signal
Strength" for user-facing concepts and reserve "channel utilization" for parsed
busy-time data if BeaconTrace can obtain it.

## Source Prompt Trace

- **Source prompt ID**: `prompt-2026-05-20-channel-footprint-graph`
- **Source**: User-provided prompt in this Codex work session.
- **Scope**: Graph behavior, rendering semantics, overlap handling,
  MHz-versus-channel-axis behavior, non-contiguous/punctured display, tooltip
  fields, and forbidden terminology.
- **Related source prompt**:
  `prompt-2026-05-20-channel-footprint-copy-help`, formalized separately in
  [AN-z3k9m](AN-z3k9m-channel-footprint-language-analysis.md).

## Input Summary

The prompt asks BeaconTrace to render a graph with these properties:

1. Horizontal labels are Wi-Fi channels, but all graph coordinates are computed
   in MHz.
2. Vertical values are RSSI in dBm, clamped to a readable range such as
   -100 dBm to -20 dBm.
3. Graph width represents advertised channel width or a set of advertised
   channel segments.
4. Shapes are schematic trapezoids by default, with a mountain shape allowed as
   an optional legacy or alternate mode.
5. Primary 20 MHz channel and wide-channel center are separate concepts.
6. A 5 GHz primary channel 36 / 80 MHz BSS must cover 5170 MHz through
   5250 MHz with a wide center of 5210 MHz, not an 80 MHz shape centered at
   5180 MHz.
7. Multiple BSSs with the same SSID remain separate graph entities when their
   BSSIDs or scan-local identities differ.
8. Non-contiguous operation such as 80+80 MHz renders as multiple segments.
9. Punctured 20 MHz subchannels render as holes, thin fills, or hatching only
   when the puncturing state is known.
10. The graph must not claim to show traffic, congestion, actual instantaneous
    RF power, or a live spectrum distribution.

## Current BeaconTrace Findings

BeaconTrace already has an analysis panel named `ChannelOccupancyPanel` and a
core `ChannelOccupancyModel`. That model renders raised-cosine area and line
plots in channel-number coordinates. It clamps RSSI between a noise floor and a
chart ceiling, emphasizes connected networks, and uses band-specific chart
domains.

That implementation is useful as a readability prototype, but it is not yet the
right domain model for the prompt:

1. The x-axis domain is channel number, not MHz.
2. The current `ChannelBlockCalculator` treats the primary channel as the center
   of the whole width, which misplaces common wide-channel cases.
3. The public labels "Channel Occupancy" and "Estimated occupied channels"
   overstate what scan metadata can prove.
4. The chart currently implies a smooth signal lobe. That can remain an
   optional visual style, but the product default should be the less
   spectrum-like trapezoid unless design validation proves otherwise.
5. There is no graph-ready representation of non-contiguous segments or
   punctured 20 MHz subchannels.

The already-created frequency model chain, especially FR-54hux and ADR-1ovcg,
addresses the source-preserving MHz model this graph needs. This analysis
therefore scopes the graph behavior and terminology rather than duplicating the
low-level frequency derivation rules.

## External Fact Check

Apple's CoreWLAN documentation confirms that `CWNetwork` exposes `ssid`,
`bssid`, `rssiValue`, `noiseMeasurement`, `wlanChannel`, and
`informationElementData`. The same documentation describes
`informationElementData` as information element data from beacon or probe
response frames. The implementation must still treat SSID and BSSID as optional
values because CoreWLAN can return unavailable identifiers, and local scan
metadata depends on the app's Wi-Fi and Location Services authorization state.

Apple's `CWChannel` documentation lists `channelBand`, `channelNumber`, and
`channelWidth` as public instance properties. It does not list a center
frequency property. Apple's `CWChannelWidth` documentation currently lists
unknown, 20 MHz, 40 MHz, 80 MHz, and 160 MHz cases. Therefore BeaconTrace must
not present 320 MHz, 80+80 MHz, or puncturing as values CoreWLAN scalar channel
width directly exposed unless parsed information elements or future API
verification prove them.

Apple's Swift Charts `AreaPlot` can plot functions or collections on macOS 15+,
which supports the existing optional mountain-style renderer. Apple's SwiftUI
`Canvas` supports immediate-mode 2D drawing but does not provide accessibility
for individual drawn elements by itself. That matters because trapezoids,
puncturing holes, hatching, and hit testing may be simpler in Canvas, but
accessibility and tooltips must be provided by adjacent SwiftUI overlays or
parallel accessible elements.

Wi-Fi Alliance's Wi-Fi CERTIFIED 7 announcement identifies 320 MHz channels as a
Wi-Fi 7 capability available where 6 GHz Wi-Fi is available. IEEE 802.11be
project material and public technical introductions also describe 320 MHz
bandwidth and efficient use of non-contiguous spectrum. This supports modeling
320 MHz and puncturing, while still requiring conservative unknown handling when
macOS APIs do not expose enough detail.

A public IEEE 802.11be technology introduction hosted by IEEE Denver describes
punctured subchannels for EHT and HE as a way to avoid subchannels that are not
available or are occupied by other users. It also shows an 80 MHz PPDU with a
punctured middle 20 MHz subchannel. This supports representing known puncturing
as per-20 MHz subchannel state without guessing it when the scan data does not
expose it.

## Terminology Direction

Use these names:

| Concept | Preferred term |
| --- | --- |
| Graph title | Channel Footprint, Channel Width and Signal Strength |
| Width source | Advertised channel width |
| Graph range | Advertised channel footprint |
| Y value | RSSI dBm, Signal Strength |
| Busy-time metric | Channel utilization |
| Live RF measurement | Measured spectrum or spectrum view |

Avoid these names for the graph:

1. Channel occupancy.
2. Channel utilization.
3. Congestion.
4. Traffic volume.
5. Actual spectrum.
6. Live power distribution.

## Display Shape Analysis

### Trapezoid

A trapezoid is the best default because it says "range plus strength" without
strongly suggesting a physical spectral curve. Its lower edge maps exactly to
the advertised left/right MHz range. The top edge is intentionally narrower for
readability, and the primary 20 MHz segment can be overlaid with a line, tint,
or border.

The trapezoid renderer should:

1. Convert every segment's left/right MHz into pixel x positions.
2. Map RSSI to a clamped y position.
3. Draw the bottom edge across the full advertised segment.
4. Draw a shorter top edge centered within the same segment.
5. Use opacity for overlap and stronger stroke/foreground treatment for the
   connected, selected, or strongest BSS when Privacy Mode is inactive.
6. Render punctured 20 MHz segments as holes, thin fill, or hatching only when
   puncturing is known.

### Mountain

The mountain style can remain an optional or legacy display mode. It may reuse
Swift Charts function plots or a sampled model, but it must be described as a
schematic readability curve. The implementation must not imply a Gaussian,
triangular, raised-cosine, or measured RF spectral shape in user-facing copy.

### 20 MHz Subchannel Rectangles

A subchannel rectangle mode is the most precise optional view once the graph
model can supply per-20 MHz segments. It is useful for puncturing and 80+80 MHz
because it can show exactly which 20 MHz pieces are represented. It should be
available as a future expert-oriented mode, not as a blocker for the first
trapezoid implementation.

## Required Graph Semantics

The graph must treat `leftMHz` and `rightMHz` as authoritative drawing bounds.
When an explicit wide center is available:

```text
leftMHz = wideCenterMHz - channelWidthMHz / 2
rightMHz = wideCenterMHz + channelWidthMHz / 2
```

When explicit segments are available, each segment has its own left/right MHz
bounds. Non-contiguous segments are not bridged by a continuous shape.

When wide center is unknown and cannot be safely derived, the graph shows a
20 MHz primary-only segment or an explicit unknown-width state. It must not draw
a wide shape centered on the primary channel.

## Derived Requirement Candidates

1. BeaconTrace must rename the scan-metadata graph concept from "Channel
   Occupancy" to "Channel Footprint" or "Channel Width and Signal Strength" in
   user-facing UI.
2. BeaconTrace must draw channel-footprint shapes from MHz-domain graph
   segments, not channel-number categories.
3. BeaconTrace must default to trapezoid shapes and treat mountain shapes as an
   optional schematic mode.
4. BeaconTrace must separate RSSI, advertised width, channel utilization, AP
   count, and measured spectrum concepts in model names, UI labels, tooltips,
   help text, and accessibility strings.
5. BeaconTrace must support separate rendering of 80+80 MHz segments and known
   punctured 20 MHz subchannels.
6. BeaconTrace must expose unknown or not-exposed-by-API states rather than
   over-infer unavailable wide-channel details.
7. BeaconTrace must provide deterministic model tests for 5 GHz primary
   channel 36 / 80 MHz placement and for non-contiguous/punctured graph input.

## Open Questions

1. Should the first implementation replace the existing mountain curve entirely
   or keep it behind a display-mode toggle?
   Initial direction: default to trapezoid, keep mountain only if there is a
   low-risk migration path and the copy clearly labels it schematic.
2. Should a custom Canvas renderer be introduced immediately?
   Initial direction: yes if trapezoids and puncturing are first-loop
   requirements; otherwise use Swift Charts for the optional mountain style and
   defer Canvas to the trapezoid implementation task.
3. How should macOS tooltips and hit testing work for dense overlapping shapes?
   Initial direction: use selection or hover state keyed by normalized graph
   entities, not raw SSID/BSSID strings, and preserve privacy-mode display.
4. Should "not exposed by API" appear in the main chart?
   Initial direction: keep it in tooltips/details. The primary chart should use
   concise unknown-state indicators to avoid clutter.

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
- IEEE 802.11be PAR detail -
  https://www.ieee802.org/11/PARs/P802_11be_PAR_Detail.pdf
- Rohde & Schwarz white paper hosted by IEEE Denver: IEEE 802.11be technology
  introduction -
  https://ieee-denver.org/wp-content/uploads/sites/23/2022/06/IEEE-802-11be-technology-introduction_wp_en_3683-4026-52_v0100.pdf
