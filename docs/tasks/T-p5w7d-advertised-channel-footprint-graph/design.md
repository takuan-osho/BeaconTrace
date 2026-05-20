# Advertised Channel Footprint Graph

## Metadata

- **ID**: T-p5w7d
- **Type**: Task Design
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Not Started
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-h8q4v](../../analysis/AN-h8q4v-advertised-channel-footprint-graph-analysis.md)
- **Requirements**: [FR-b2x9k](../../requirements/FR-b2x9k-advertised-channel-footprint-graph.md), [FR-q6v8n](../../requirements/FR-q6v8n-channel-footprint-copy-and-help.md), [FR-54hux](../../requirements/FR-54hux-wifi-channel-frequency-model.md), [FR-q9x2p](../../requirements/FR-q9x2p-privacy-mode-sensitive-display-redaction.md), [FR-cf9il](../../requirements/FR-cf9il-target-ui-analysis-surface.md), [NFR-ubj4m](../../requirements/NFR-ubj4m-visual-verification-confidence.md)
- **Related ADRs**: [ADR-r6m3q](../../adr/ADR-r6m3q-advertised-footprint-rendering-semantics.md), [ADR-c9d2f](../../adr/ADR-c9d2f-non-spectrum-footprint-language.md), [ADR-1ovcg](../../adr/ADR-1ovcg-frequency-first-channel-model.md), [ADR-esxfh](../../adr/ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-p5w7d plan](plan.md), [T-w8n4f](../T-w8n4f-channel-footprint-copy-and-help/design.md), [T-n7fw0](../T-n7fw0-wifi-channel-frequency-model/design.md), [T-k7p9x](../T-k7p9x-channel-occupancy-curves/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Objective

Replace the current channel-number-domain channel occupancy chart with a
frequency-first advertised channel-footprint graph. The new graph defaults to a
trapezoid schematic, keeps channel labels for users, uses RSSI dBm for height,
and avoids claiming to show spectrum, utilization, traffic, or congestion.

This task must not start implementation until the T-n7fw0 frequency-first
identity and segment model is complete enough to provide scan-local missing
BSSID identity, MHz segment bounds, explicit non-contiguous segments,
puncturing state when parsed, and unknown-state provenance. The current
scalar-only `ChannelInfo.block` path is not a sufficient input for this task.

## Proposed Model Additions

Build on the frequency-first model from T-n7fw0. The graph renderer should not
consume `WiFiNetwork` or `CWNetwork` directly.

```swift
public struct ChannelFootprintGraphEntity: Identifiable, Equatable, Sendable {
    public var id: WiFiBSSIdentity
    public var displaySSID: SSIDDisplayValue
    public var displayBSSID: PrivacySafeDisplayValue
    public var band: WiFiBand
    public var primaryChannelNumber: Int?
    public var primaryCenterFrequencyMHz: Int?
    public var segments: [ChannelFootprintSegment]
    public var rssiDbm: Int?
    public var clampedRSSIDbm: Double
    public var securitySummary: SecurityInfo?
    public var dataSources: Set<WiFiDataSource>
    public var uncertainty: ChannelGraphUncertainty
    public var isConnected: Bool
    public var isSelected: Bool
    public var privacyModeNeutralizesConnectedState: Bool
}

public struct ChannelFootprintSegment: Identifiable, Equatable, Sendable {
    public var id: ChannelSegmentID
    public var centerFrequencyMHz: Int
    public var widthMHz: Int
    public var leftMHz: Int
    public var rightMHz: Int
    public var primarySubchannel: ChannelSubchannel?
    public var subchannels: [ChannelSubchannel]
    public var dataSources: Set<WiFiDataSource>
}

public struct ChannelSubchannel: Identifiable, Equatable, Sendable {
    public var id: ChannelSegmentID
    public var centerFrequencyMHz: Int
    public var widthMHz: Int
    public var channelNumber: Int?
    public var isPrimary: Bool
    public var isPunctured: Bool
}
```

The final implementation may adapt names to the existing BeaconTrace model, but
it must preserve these semantics.

## Rendering Design

### Default Trapezoid Renderer

Use a focused SwiftUI view that maps MHz to local x coordinates and RSSI to y
coordinates. Trapezoids, hatching, cutouts, and per-shape hit regions should be
implemented with Canvas, custom `Shape`s, or another isolated custom drawing
view. Canvas is acceptable only if the view provides accessible parallel content,
keyboard access, visible focus, and hover/selection hit regions.

For each segment:

1. `xLeft = scaleX(segment.leftMHz)`.
2. `xRight = scaleX(segment.rightMHz)`.
3. `yPeak = scaleY(entity.clampedRSSIDbm)`.
4. The bottom edge spans `xLeft...xRight`.
5. The top edge spans a shorter range centered within `xLeft...xRight`.
6. Stroke or overlay the primary 20 MHz subchannel when known.
7. Draw punctured subchannels as transparent cutouts, hatch overlays, or reduced
   opacity rectangles.

Use translucency for normal overlap. Bring selected and connected entities to
the front while Privacy Mode is inactive. While Privacy Mode is active, remove
connected-specific ordering, color, stroke, symbol, tooltip, accessibility,
legend, and copy/export signals for individual entities. For non-selected dense
graphs, sort front-to-back by selection, privacy-allowed connected state,
stronger RSSI, then narrower width so narrow/strong shapes remain discoverable.
Selected, primary, punctured, unknown, and focused states must use redundant
non-color-only cues.

### Optional Mountain Renderer

The existing raised-cosine logic can be retained only as an optional schematic
mode. If kept, rename the model and copy away from occupancy terminology and
sample over MHz ranges instead of channel-number ranges.

### Axis Labels

The graph x-axis domain is a frequency range for the selected band. Labels are
channel labels placed at corresponding center frequencies. The axis must not
use equally spaced category labels for channels.

Recommended first-loop axis labels:

| Band | Labels |
| --- | --- |
| 2.4 GHz | ch1, ch6, ch11, ch13 when visible; ch14 only when present or supported. |
| 5 GHz | Common 20 MHz labels such as ch36, ch40, ch44, ch48, plus labels around visible data. |
| 6 GHz | Labels around visible data; avoid crowding the full 6 GHz range. |

## Tooltip and Detail Design

The graph detail provider should return privacy-safe values for:

1. SSID.
2. BSSID.
3. Band.
4. Primary channel.
5. Primary center frequency MHz.
6. Advertised channel width MHz.
7. Wide channel center frequency MHz when known.
8. RSSI dBm.
9. Security summary.
10. Data source.
11. Uncertainty.
12. Note: advertised channel footprint, not live spectrum.

## Unknown-State Design

Use explicit uncertainty states:

| State | Graph behavior |
| --- | --- |
| Unknown width | Show primary 20 MHz only or a compact unknown-width marker. |
| Ambiguous wide center | Show primary 20 MHz only with detail note. |
| Unknown band | Do not render in band graph; list in details/table. |
| Invalid primary channel | Do not render a fake segment. |
| Not exposed by API | Show in details when `CWChannel.channelWidth` cannot provide 320 MHz, 80+80, or puncturing detail and parsed information elements did not fill the gap. |

## Accessibility and Interaction Design

The graph must not rely on hover-only or Canvas-only interaction:

1. Provide one keyboard-reachable SwiftUI item per graph entity or segment.
2. Use stable focus order within the selected band.
3. Show a visible focus indicator.
4. Provide accessible name, value, description, and hint.
5. Provide detail access without hover.
6. Validate at least one fixture flow with keyboard-only navigation and
   VoiceOver. Use Accessibility Inspector only as supplemental static-tree
   validation.
7. In Privacy Mode, validate that raw identifiers and connected-state identity
   are absent from graph accessibility output.

## Testing Strategy

Add unit tests in `BeaconTraceCore` for:

1. MHz to x-domain graph entity generation.
2. 5 GHz primary channel 36 / 80 MHz bounds: 5170 MHz through 5250 MHz.
3. Primary channel marker at 5180 MHz for the same BSS.
4. 2.4 GHz channel 1/6/11 overlap using frequency bounds.
5. Unknown width fallback.
6. Ambiguous wide center fallback.
7. 80+80 input producing two segments.
8. Punctured 80 MHz input preserving per-20 MHz puncture state.
9. RSSI clamp while preserving raw RSSI.
10. Same-SSID/different-BSSID graph separation.
11. Missing-BSSID scan-local identities not merging only by SSID.
12. Privacy-mode strings avoiding raw SSID and BSSID in graph details.
13. Privacy-mode graph ordering and styling not identifying the connected BSS.
14. Keyboard-accessible graph detail items and stable focus order.

Add visual verification with fixture data for:

1. Dense 2.4 GHz overlap.
2. 5 GHz primary channel 36 / 80 MHz.
3. Connected BSS emphasis.
4. Unknown-width state.
5. Punctured segment, if fixture data exists; otherwise document the visual
   verification as blocked until parsed fixture data exists.
6. Privacy Mode with connected BSS present.
7. Keyboard-only and VoiceOver detail access, with Accessibility Inspector as
   supplemental static-tree validation.

## Migration Notes

1. Introduce new model names and string keys before removing compatibility
   wrappers around `ChannelOccupancyModel`.
2. Replace public `channelOccupancy` strings with `channelFootprint` strings.
3. Keep existing tests for signal quality and table behavior intact.
4. Update accessibility tests to assert footprint language.
5. Avoid broad UI restyling while migrating graph semantics.
6. Keep graph copy implementation aligned with T-w8n4f rather than duplicating
   localization decisions here.

## Commit Traceability

Implementation commits for this task should reference:

- `Implements: FR-b2x9k`
- `Related ADR: ADR-r6m3q`
- `Depends on: FR-54hux`
- `Task: T-p5w7d`

## External References

- Apple Developer Documentation: SwiftUI `Canvas` -
  https://developer.apple.com/documentation/swiftui/canvas
- Apple Developer Documentation: Swift Charts `AreaPlot` -
  https://developer.apple.com/documentation/charts/areaplot
