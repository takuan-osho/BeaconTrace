# Wi-Fi Channel Frequency Model

## Metadata

- **ID**: T-n7fw0
- **Type**: Task Design
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Not Started
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-n42fv](../../analysis/AN-n42fv-wifi-channel-frequency-modeling.md)
- **Requirements**: [FR-54hux](../../requirements/FR-54hux-wifi-channel-frequency-model.md), [FR-cf9il](../../requirements/FR-cf9il-target-ui-analysis-surface.md)
- **Related ADRs**: [ADR-1ovcg](../../adr/ADR-1ovcg-frequency-first-channel-model.md), [ADR-esxfh](../../adr/ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-n7fw0 plan](plan.md), [T-k7p9x](../T-k7p9x-channel-occupancy-curves/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Objective

Replace BeaconTrace's channel-number-domain occupancy input with a
frequency-first model that can correctly render primary channels, continuous
wide channels, 80+80 MHz operation, puncturing, RSSI, noise, utilization, and
unknown values.

This task is a design and implementation plan. It does not require adding
packet capture, private APIs, or third-party frameworks.

## Proposed Domain Model

The first implementation should avoid a second scan source of truth. Prefer
adding the channel-frequency fields to the existing `WiFiNetwork` / `ChannelInfo`
flow, or define `WiFiBSS` only as a normalized projection from `WiFiNetwork`.
The final code may adapt names to the existing `WiFiNetwork`, `ChannelInfo`,
`SecurityInfo`, and `WiFiBand` types, but it should preserve this shape:

```swift
public struct WiFiBSS: Identifiable, Equatable, Sendable {
    public var id: WiFiBSSIdentity
    public var ssid: String?
    public var bssid: BSSID?
    public var band: WiFiBand
    public var primaryChannelNumber: Int?
    public var primaryCenterFrequencyMHz: Int?
    public var advertisedChannelWidthMHz: Int?
    public var wideChannelCenterFrequencyMHz: Int?
    public var channelSegments: [ChannelSegment]
    public var primarySegment: ChannelSegment?
    public var rssiDbm: Int?
    public var noiseDbm: Int?
    public var channelUtilization: Double?
    public var securitySummary: SecurityInfo?
    public var dataSources: Set<WiFiDataSource>
}

public struct ChannelSegment: Identifiable, Equatable, Sendable {
    public var id: ChannelSegmentID
    public var centerFrequencyMHz: Int
    public var widthMHz: Int
    public var channelNumber: Int?
    public var isPrimary: Bool
    public var isPunctured: Bool
    public var dataSources: Set<WiFiDataSource>

    public var lowerFrequencyMHz: Int {
        centerFrequencyMHz - widthMHz / 2
    }

    public var upperFrequencyMHz: Int {
        centerFrequencyMHz + widthMHz / 2
    }
}

public enum WiFiDataSource: String, CaseIterable, Hashable, Sendable {
    case coreWLAN
    case coreWLANInformationElements
    case beaconInformationElements
    case probeResponseInformationElements
    case derived
}
```

`WiFiBSSIdentity` should prefer BSSID when present. Missing-BSSID observations
must remain distinct enough not to collapse by SSID alone. One acceptable shape
is:

```swift
public enum WiFiBSSIdentity: Hashable, Sendable {
    case bssid(BSSID)
    case observation(ScanObservationKey)
}
```

The current `NetworkObservationID` fallback of `ephemeral:<ssid>` is not enough
for this requirement because two missing-BSSID results with the same SSID would
still collapse. The implementation should add a scan-local observation key, or
otherwise augment missing-BSSID identity with deterministic scan-local
distinguishers that are not persisted as user identity.

`WiFiBSSIdentity` is a private implementation identity. It must not conform to
`CustomStringConvertible` with raw values, appear as a chart series label, appear
in accessibility output, be exported, or be logged. Presentation code must use
privacy-safe display values generated through the existing privacy context or a
BSS-aware equivalent.

`ScanObservationKey` must be opaque and scan-snapshot scoped. It must not be a
stable hash of SSID, IE bytes, RSSI, channel, or other radio-environment
fingerprints. It should be deterministic in tests through injected fixture order
or an explicit test key generator.

`ChannelSegmentID` must also be stable value data. It should be derived from the
owning BSS identity plus segment role or index and normalized center/width, not
from a random UUID and not from frequency alone.

## Normalized Graph Model

SwiftUI and Swift Charts should consume graph-ready data rather than raw scan
objects:

```swift
public struct ChannelGraphNetwork: Identifiable, Equatable, Sendable {
    public var id: WiFiBSSIdentity
    public var displayName: SSIDDisplayValue
    public var displayNameIsPlaceholder: Bool
    public var bssidDisplayName: PrivacySafeDisplayValue
    public var band: WiFiBand
    public var primaryChannelNumber: Int?
    public var primaryCenterFrequencyMHz: Int?
    public var segments: [ChannelSegment]
    public var rssiDbm: Int?
    public var noiseDbm: Int?
    public var channelUtilization: Double?
    public var isConnected: Bool
    public var widthDescription: String
    public var uncertainty: ChannelGraphUncertainty
}

public enum ChannelGraphUncertainty: Equatable, Sendable {
    case none
    case unknownWidth
    case unknownBand
    case invalidPrimaryChannel
    case ambiguousWideCenter
}
```

The chart may continue using the raised-cosine approach from T-k7p9x, but the
curve domain must be `lowerFrequencyMHz ... upperFrequencyMHz`. Axis labels may
show channel numbers by mapping known channel centers back to labels.

Core domain types should prefer integer MHz values for centers and widths.
Rendering adapters may convert them to `Double` for Swift Charts. If any `Double`
input is accepted from parser or future APIs, construction must reject NaN,
infinite, negative, zero-width, and out-of-band values before building graph
segments.

## Frequency Conversion

Add a pure converter in `BeaconTraceCore`, for example
`WiFiChannelFrequencyConverter`.

Required fallback conversion:

| Band | Rule |
| --- | --- |
| 2.4 GHz channels 1...13 | `2407 + 5 * channel` MHz |
| 2.4 GHz channel 14 | `2484` MHz |
| 5 GHz | `5000 + 5 * channel` MHz |
| 6 GHz regular sequence | `5950 + 5 * channel` MHz for supported regular 6 GHz channel labels |
| 6 GHz channel 2 | Special 5935 MHz case, or `nil` if the first implementation does not support the operating-class table |
| Unknown | `nil` |

The converter must not assert regulatory legality. If the UI later needs
country-specific supported-channel display, use CoreWLAN
`supportedWLANChannels()` / `countryCode()` as a separate source.
It must also avoid applying the regular 6 GHz formula to every integer channel;
unsupported 6 GHz labels return `nil` until the table covers them.

## Wide-Center and Segment Derivation

Add a pure segment builder, for example `WiFiChannelSegmentBuilder`, with this
input:

```swift
public struct ChannelDerivationInput: Equatable, Sendable {
    public var band: WiFiBand
    public var primaryChannelNumber: Int?
    public var advertisedWidthMHz: Int?
    public var explicitWideCenterFrequencyMHz: Int?
    public var explicitSegments: [ChannelSegment]
    public var dataSources: Set<WiFiDataSource>
}
```

Derivation behavior:

1. If `explicitSegments` is non-empty, preserve those as authoritative graph
   segments only after validating positive width, plausible band range, finite
   center, non-empty provenance, and stable segment identity.
2. Else, if `explicitWideCenterFrequencyMHz` and a continuous width are known,
   create one continuous occupied segment from the explicit center and width.
3. Else, derive 40/80/160 MHz continuous occupied segments only if the valid block table
   for the band and width contains the primary exactly once.
4. Else, return the primary segment when available plus the exact uncertainty:
   `.unknownWidth` for missing scalar width, `.ambiguousWideCenter` for known
   wide width with no safe center. If no primary segment is available, return no
   segments and `.unknownBand` or `.invalidPrimaryChannel`.
5. Independently of the occupied segment decision, create a primary 20 MHz
   segment whenever the primary center is known.

### Block Table Policy

Use explicit block tables or deterministic block generators in tests. The
implementation must prefer correctness over clever formulas.

5 GHz examples:

| Width | Primary channels | Wide center |
| --- | --- | --- |
| 40 MHz | 36, 40 | 5190 MHz |
| 80 MHz | 36, 40, 44, 48 | 5210 MHz |
| 160 MHz | 36, 40, 44, 48, 52, 56, 60, 64 | 5250 MHz |
| 80 MHz | 149, 153, 157, 161 | 5775 MHz |
| 160 MHz | 100, 104, 108, 112, 116, 120, 124, 128 | 5570 MHz |

6 GHz examples:

| Width | Primary channels | Wide center |
| --- | --- | --- |
| 20 MHz | 1 | 5955 MHz |
| 80 MHz | 1, 5, 9, 13 | 5985 MHz |
| 160 MHz | 1, 5, 9, 13, 17, 21, 25, 29 | 6025 MHz |
| 160 MHz | 33, 37, 41, 45, 49, 53, 57, 61 | 6185 MHz |
| 80 MHz | 97, 101, 105, 109 | 6465 MHz |

First-loop policy:

1. Do not derive 2.4 GHz 40 MHz without parsed secondary-channel offset.
2. Do not derive 320 MHz without explicit center or parsed EHT operation data.
3. Do not synthesize non-contiguous segments from scalar width.
4. Do not synthesize puncturing from overlap.

## CoreWLAN Mapping

Update `CoreWLANScanner` conversion to preserve:

1. `CWNetwork.ssid` and `CWNetwork.bssid`.
2. `CWNetwork.rssiValue` as `rssiDbm`.
3. `CWNetwork.noiseMeasurement` as `noiseDbm`.
4. `CWNetwork.wlanChannel.channelNumber`.
5. `CWNetwork.wlanChannel.channelBand`.
6. `CWNetwork.wlanChannel.channelWidth`.
7. `CWNetwork.informationElementData` as parser input, not log output.

CoreWLAN width mapping remains:

| CoreWLAN width | Model width |
| --- | --- |
| `.width20MHz` | 20 |
| `.width40MHz` | 40 |
| `.width80MHz` | 80 |
| `.width160MHz` | 160 |
| `.widthUnknown` / unknown default | `nil` |

320 MHz, 80+80 MHz, and puncturing enter the model only through parsed IEs or
future public API support.

CoreWLAN-provided `informationElementData` must use `.coreWLANInformationElements`
or equivalent provenance. Do not label it as beacon-only or probe-response-only
unless a future source proves the frame origin.

## Information Element Parsing

Extend IE parsing incrementally:

1. Preserve the existing security parsing behavior.
2. Add a channel-operation parse result type separate from `SecurityInfo`.
3. Parse only fields backed by tests and fixtures.
4. Return optional fields for wide center, non-contiguous segments, BSS Load
   utilization, and puncturing.
5. Treat malformed or unsupported IEs as unknown, not as default 20 MHz truth.
6. Output only whitelisted normalized fields. Parser models and errors must not
   retain raw `Data`, hex dumps, SSID IE contents, vendor payload bodies, or
   per-network diagnostic dumps.
7. Cap element count and element length according to the IE envelope, reject
   impossible widths/centers, and degrade malformed values to unknown.

The first implementation may ship the data model and safe derivation without
full HE/EHT parsing if fixtures are not available. The model must still be able
to receive those values later.

## Representative Test Cases

| Case | Expected result |
| --- | --- |
| 2.4 GHz channel 1 | center 2412 MHz, 20 MHz range 2402...2422 MHz |
| 2.4 GHz channel 6 | center 2437 MHz, 20 MHz range 2427...2447 MHz |
| 2.4 GHz channel 11 | center 2462 MHz, 20 MHz range 2452...2472 MHz |
| 2.4 GHz channel 13 | center 2472 MHz |
| 2.4 GHz channel 14 | center 2484 MHz and special-case coverage |
| 2.4 GHz channel 6 / 40 MHz without secondary offset | one primary 20 MHz segment plus `.ambiguousWideCenter` |
| 5 GHz channel 36 | primary center 5180 MHz |
| 5 GHz channel 36 / 80 MHz | wide center 5210 MHz, range 5170...5250 MHz |
| 5 GHz channel 36 / 80 MHz regression | must not produce range 5140...5220 MHz |
| 5 GHz explicit 80+80 | two 80 MHz segments, not one 160 MHz segment |
| 5 GHz explicit 80+80 centers 5210 and 5775 MHz | two segments with ranges 5170...5250 and 5735...5815 MHz, both preserving explicit provenance |
| Explicit 80 MHz punctured 5220 MHz subsegment | four 20 MHz subsegments, with only the 5220 MHz segment marked `isPunctured` |
| 6 GHz channel 1 | primary center 5955 MHz |
| 6 GHz channel 2 | center 5935 MHz if explicitly supported; otherwise unknown, never 5960 MHz |
| 6 GHz channel 1 / 80 MHz | wide center 5985 MHz, range 5945...6025 MHz |
| 6 GHz channel 33 / 320 MHz without explicit center | ambiguous or unknown wide center |
| Unknown CoreWLAN width | scalar width nil; primary-only graph if primary is known |
| Duplicate SSID, different BSSID | two `WiFiBSSIdentity.bssid` graph networks |
| Missing BSSID, same SSID | no SSID-only merge |
| RSSI -50 dBm and channel utilization 0.7 | RSSI remains graph height; utilization remains separate metric |
| Unknown scalar width with known primary | one primary 20 MHz segment plus `.unknownWidth` |
| Known unsafe wide width with known primary | one primary 20 MHz segment plus `.ambiguousWideCenter` |
| Unknown band or invalid primary | no occupied segment plus `.unknownBand` or `.invalidPrimaryChannel` |
| Privacy sentinel SSID/BSSID/IE bytes | absent from graph labels, legends, accessibility, CSV/copy, logs, and diagnostics in privacy mode |
| Hostile SSID with formula/control/bidi/newline content | sanitized display/export value |

## Migration Notes

1. Introduce new core model and tests without removing `ChannelInfo.block`.
2. Update `ChannelOccupancyModel` to consume frequency segments.
3. Change chart x-domain from channel-number `Double` values to MHz values.
4. Add channel-number annotations by deriving axis labels from known centers.
5. Update existing fixture expectations for 2.4 GHz 40 MHz, 5 GHz 100 / 160,
   5 GHz 149 / 80, 6 GHz 37 / 160, and 6 GHz 101 / 80.
6. Rewrite `AnalysisSurfaceModelTests`, fixture tests, and chart-model tests that
   assert channel-number-domain blocks.
7. Remove or rewrite old `ChannelBlockCalculatorTests` once the new tests cover
   current behavior.
8. Keep CSV export columns stable unless a later requirement adds new fields, but
   apply SSID/identity sanitization consistently.

## Commit Traceability

Implementation commits for this task should reference:

- `Implements: FR-54hux`
- `Related ADR: ADR-1ovcg`
- `Task: T-n7fw0`

## External References

- Apple Developer Documentation: `CWNetwork` -
  https://developer.apple.com/documentation/corewlan/cwnetwork
- Apple Developer Documentation: `CWChannel` -
  https://developer.apple.com/documentation/corewlan/cwchannel
- Apple Developer Documentation: `CWChannelWidth` -
  https://developer.apple.com/documentation/corewlan/cwchannelwidth
- Apple Developer Documentation: Swift Charts `AreaPlot` -
  https://developer.apple.com/documentation/charts/areaplot
- Apple Developer Documentation: Swift Charts `LinePlot` -
  https://developer.apple.com/documentation/charts/lineplot
- Rohde & Schwarz white paper hosted by IEEE Denver: IEEE 802.11be technology
  introduction -
  https://ieee-denver.org/wp-content/uploads/sites/23/2022/06/IEEE-802-11be-technology-introduction_wp_en_3683-4026-52_v0100.pdf
- Linux ath12k patch discussion citing IEEE Std 802.11ax-2021 Table E-4 for
  6 GHz channel 2 at 5935 MHz -
  https://lists.infradead.org/pipermail/ath12k/2024-March/001785.html
