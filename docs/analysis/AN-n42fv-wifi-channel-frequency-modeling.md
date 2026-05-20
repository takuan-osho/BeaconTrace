# Wi-Fi Channel Frequency Modeling Analysis

## Metadata

- **ID**: AN-n42fv
- **Type**: Analysis
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Active
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-e3s2i](AN-e3s2i-target-ui-ux-gap-analysis.md)
- **Requirements**: [FR-cf9il](../requirements/FR-cf9il-target-ui-analysis-surface.md), [FR-54hux](../requirements/FR-54hux-wifi-channel-frequency-model.md)
- **Related ADRs**: [ADR-esxfh](../adr/ADR-esxfh-native-analysis-surface-rendering.md), [ADR-1ovcg](../adr/ADR-1ovcg-frequency-first-channel-model.md)
- **Tasks**: [T-k7p9x](../tasks/T-k7p9x-channel-occupancy-curves/design.md), [T-n7fw0](../tasks/T-n7fw0-wifi-channel-frequency-model/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Purpose

Turn the channel-width prompt into a BeaconTrace-specific specification path
for modeling nearby BSS channel occupancy. The primary product need is a graph
that labels Wi-Fi channels for humans while positioning and sizing every
rendered shape by MHz frequency.

The analysis also checks the prompt against current BeaconTrace code and
external API facts. The most important correction is that macOS CoreWLAN exposes
channel number, band, and channel width through `CWChannel`, but the public
`CWChannel` API does not expose a center-frequency property. BeaconTrace must
therefore preserve the source of every frequency value and mark standard-based
or information-element-based calculations as derived or parsed, rather than
pretending they were returned directly by CoreWLAN.

## Input Summary

The prompt asks for Swift-ready modeling of:

1. BSS-scoped Wi-Fi observations, preferably keyed by BSSID rather than SSID.
2. Channel number labels for UI and MHz frequencies for internal calculation.
3. Primary channel, primary center frequency, advertised width, optional wide
   channel center frequency, RSSI, noise, channel utilization, security summary,
   and data-source provenance.
4. Continuous widths of 20, 40, 80, 160, and 320 MHz.
5. Non-contiguous widths such as 80+80 MHz as multiple channel segments.
6. Puncturing as per-20 MHz segment state.
7. Safe drawing-range calculation that never draws an 80 MHz block centered on
   a 20 MHz primary center such as channel 36 / 5180 MHz.
8. Unknown-value behavior that avoids over-inference when macOS or information
   elements do not provide enough data.
9. Normalized graph structures and representative tests.

## Current BeaconTrace Findings

BeaconTrace already has a working native scan pipeline:

| Area | Current state |
| --- | --- |
| Scan source | `CoreWLANScanner` reads `CWNetwork` values from CoreWLAN. |
| Identity | `WiFiNetwork` stores optional `ssid`, optional `BSSID`, and a `NetworkObservationID`. |
| Channel model | `ChannelInfo` stores `primary`, `band`, optional `widthMHz`, and optional `block`. |
| Rendering model | `ChannelOccupancyModel` reads `ChannelInfo.block` and renders raised-cosine curves in channel-number coordinates. |
| Width support | `CoreWLANScanner.width(from:)` maps CoreWLAN widths 20, 40, 80, and 160 MHz; unknown widths become `nil`. |
| IE parsing | `InformationElementParser` currently extracts security-related RSN/WPA data only. |

The current `ChannelBlockCalculator` is intentionally simple but conflicts with
the requested specification:

1. It uses channel numbers as the drawing coordinate, not MHz frequencies.
2. It treats the primary channel number as the center of the whole width.
3. Its 80 MHz test passes by using primary `42`, which is a center-like label,
   not a real 20 MHz primary channel from a scanned BSS.
4. For a real 5 GHz network with primary channel 36 and 80 MHz width, this
   approach would center the curve on channel 36 instead of the valid 80 MHz
   block centered at 5210 MHz.

The new specification should replace this approximation with a frequency-first
model before further chart polish depends on the old behavior.

Additional implementation risks found during adversarial review:

1. The current missing-BSSID identity fallback is SSID-derived, so it can still
   merge separate scan results that share an SSID but lack BSSID.
2. Adding a full `WiFiBSS` scan entity beside `WiFiNetwork` could create two
   sources of truth for SSID, BSSID, RSSI, security, and channel fields.
3. CoreWLAN does not tell BeaconTrace whether `informationElementData` came from
   a beacon or probe response, so beacon/probe-specific provenance is not
   justified for current CoreWLAN input.
4. Existing fixture data and tests include 2.4 GHz 40 MHz and channel-number
   block expectations that will fail under the safer primary-only fallback.
5. New identity and graph models must be explicitly covered by the existing
   privacy-mode non-rendering contract.

## External Fact Check

### CoreWLAN

Apple's CoreWLAN documentation confirms that `CWNetwork` exposes read-only
network properties including `ssid`, `bssid`, `rssiValue`, `noiseMeasurement`,
`wlanChannel`, and `informationElementData`. The `informationElementData`
property is beacon or probe-response information-element data.

Apple's `CWChannel` documentation lists only `channelBand`, `channelNumber`,
and `channelWidth` as public instance properties. `CWChannelWidth` currently
documents `widthUnknown`, `width20MHz`, `width40MHz`, `width80MHz`, and
`width160MHz`. It does not document 320 MHz or 80+80 MHz width cases.

Apple's `supportedWLANChannels()` documentation says supported channels are
queried for the active country code. This reinforces the prompt's warning that
valid channels and regulatory availability are region-dependent.

### IEEE and Wi-Fi Channel Numbering

IEEE 802.11 working-group archive material for 2.4 GHz channelization lists
channels 1 through 13 at 5 MHz spacing from 2412 MHz through 2472 MHz, with
channel 14 at 2484 MHz for Japan-specific operation. The same archive material
marks regional support differences, so BeaconTrace should not hard-code
regulatory availability as if every channel is valid everywhere.

IEEE 802.11 working-group archive material for 5 GHz OFDM channelization defines
5 GHz center frequencies using:

```text
centerFrequencyMHz = 5000 + 5 * channelNumber
```

That formula explains why channels 36, 40, 44, and 48 have centers 5180, 5200,
5220, and 5240 MHz, and why their 80 MHz block center is 5210 MHz.

For 6 GHz, the implementation should use the modern 6 GHz 802.11 convention
only as a standards-derived fallback when CoreWLAN and parsed information
elements do not provide better data. This fallback must be table- or
operating-class-aware rather than a formula applied to every integer channel:

```text
regular 6 GHz sequence: centerFrequencyMHz = 5950 + 5 * channelNumber
special channel 2: centerFrequencyMHz = 5935
```

The regular 20 MHz channel sequence includes labels such as 1, 5, 9, and 13.
Channel 2 is a special 5935 MHz case; if BeaconTrace does not implement an
operating-class table for it in the first loop, it must return unknown rather
than incorrectly applying the regular formula. Wider 6 GHz block derivation must
remain conservative, especially for 320 MHz, because overlapping 320 MHz
channelization can make the wide center ambiguous from a primary channel alone.
A non-normative IEEE 802.11be technology white paper cross-checks the 320 MHz
risk by describing overlapping 320 MHz-1 and 320 MHz-2 channelization in the
6 GHz band.

### Wi-Fi 7 and 320 MHz

Wi-Fi Alliance's Wi-Fi CERTIFIED 7 announcement lists 320 MHz channels as a
Wi-Fi 7 capability available where the 6 GHz band is available to Wi-Fi. That
supports including 320 MHz in the domain model even though today's CoreWLAN
`CWChannelWidth` enum does not expose a 320 MHz case.

### Swift Charts

BeaconTrace already targets macOS 15. Apple documentation for Swift Charts
`AreaPlot` and `LinePlot` says those APIs are available on macOS 15 and support
function or collection plotting. The frequency-first model can therefore feed
the existing raised-cosine chart approach without lowering the deployment
target or adding a third-party charting dependency.

## Resolved Prompt Corrections

| Prompt point | Resolution |
| --- | --- |
| "CoreWLAN may return center frequency" | Current public CoreWLAN docs do not show such a property. Treat center frequency as parsed or derived unless another public API is verified later. |
| `bssid: String` as non-optional | BSS-scoped identity is correct, but CoreWLAN exposes optional `bssid`. The implementation model must tolerate missing BSSID and avoid merging unrelated APs by SSID. |
| Single `advertisedChannelWidthMHz` | Keep a scalar advertised width for display and compatibility, but graphing must consume one or more `ChannelSegment` values. |
| 320 MHz support | Model it, but expect CoreWLAN to report unknown or at most 160 MHz until a parsed EHT source proves otherwise. |
| 80+80 as one width | Reject. Represent non-contiguous operation as separate segments. |
| Puncturing | Represent at 20 MHz subsegment granularity when parsed. Do not infer puncturing from RSSI or overlap. |
| Primary-only wide-center inference | Reject except for explicitly enumerated, unambiguous standard channel blocks. Add `.derived` provenance when used. |
| Separate beacon/probe provenance from CoreWLAN | Reject for current CoreWLAN input. Use a generic CoreWLAN information-element source until a source can prove frame type. |

## Modeling Direction

BeaconTrace should introduce a source-preserving BSS channel model with these
rules:

1. Store observations per BSS whenever BSSID is present.
2. Keep SSID as a display attribute, not the grouping key.
3. Use MHz frequencies for all graph domains, ranges, overlap calculations, and
   sorting by occupied spectrum.
4. Keep channel numbers only as labels or source metadata.
5. Store a primary 20 MHz segment separately from the overall continuous or
   non-contiguous occupied segments.
6. Attach provenance to values that come from CoreWLAN scalar fields, CoreWLAN
   information-element data, explicitly sourced beacon/probe-response
   information elements, or standard-based derivation.
7. Prefer parsed information elements over width-only inference when they
   describe wide centers, 80+80 segments, BSS Load, or puncturing.
8. Degrade to a 20 MHz primary segment or an explicit unknown-width UI state
   when the safe wide-center calculation cannot be made.

## Safe Derivation Rules

The implementation may derive a continuous block only when all of these are
true:

1. Band is known.
2. Primary center frequency is known or safely derivable from a valid channel
   and band mapping.
3. Width is a recognized continuous width: 20, 40, 80, or 160 MHz.
4. The primary center fits exactly one valid standard block for the band and
   width.
5. Regional support is not asserted unless CoreWLAN supported-channel or
   country-code data confirms it.

The implementation must not derive:

1. 2.4 GHz 40 MHz wide centers from primary channel and width alone without a
   secondary-channel offset or parsed operation data.
2. 6 GHz 320 MHz centers from primary channel alone when multiple overlapping
   320 MHz channels could contain the primary.
3. 80+80 MHz or puncturing from a single scalar width.
4. Channel utilization from RSSI, width, network count, or overlap.

## Derived Requirement Candidates

1. BeaconTrace must replace channel-number-domain occupancy calculations with
   MHz-domain calculations.
2. BeaconTrace must preserve data provenance for CoreWLAN, information element,
   and standards-derived values.
3. BeaconTrace must model BSS observations without merging separate BSSIDs that
   share an SSID.
4. BeaconTrace must represent continuous, non-contiguous, and punctured channel
   occupancy as graph-ready segments.
5. BeaconTrace must expose unknown values explicitly and avoid false precision.
6. BeaconTrace must include deterministic tests for channel-frequency
   conversion, wide-center derivation, non-contiguous segments, puncturing, and
   unknown fallback.
7. BeaconTrace must extend privacy-mode tests to any new BSS identity, graph
   label, accessibility, export, and diagnostic surfaces.

## Open Questions

1. Which information elements should be parsed in the first implementation
   loop: VHT Operation only, or VHT plus HE/EHT Operation?
   Initial direction: add the model and deterministic derivation first, then
   parse only the IE fields needed for 80/160/80+80 correctness when fixture
   data is available.
2. Should graph y values remain RSSI dBm or become a normalized quality score?
   Initial direction: keep RSSI dBm as the graph height and use quality only for
   color or secondary display.
3. Should missing BSSID observations be shown in the channel graph?
   Initial direction: yes, if channel data is otherwise valid, but they must not
   be merged into an SSID-level BSS identity.
4. Should channel utilization be included in the first graph model?
   Initial direction: store it when parsed, but render it separately from RSSI
   and channel-width occupancy.

## External References

- Apple Developer Documentation: `CWNetwork` -
  https://developer.apple.com/documentation/corewlan/cwnetwork
- Apple Developer Documentation: `CWNetwork.informationElementData` -
  https://developer.apple.com/documentation/corewlan/cwnetwork/informationelementdata
- Apple Developer Documentation: `CWNetwork.rssiValue` -
  https://developer.apple.com/documentation/corewlan/cwnetwork/rssivalue
- Apple Developer Documentation: `CWNetwork.noiseMeasurement` -
  https://developer.apple.com/documentation/corewlan/cwnetwork/noisemeasurement
- Apple Developer Documentation: `CWChannel` -
  https://developer.apple.com/documentation/corewlan/cwchannel
- Apple Developer Documentation: `CWChannelWidth` -
  https://developer.apple.com/documentation/corewlan/cwchannelwidth
- Apple Developer Documentation: `CWInterface.supportedWLANChannels()` -
  https://developer.apple.com/documentation/corewlan/cwinterface/supportedwlanchannels()
- IEEE 802.11 working-group archive: 2.4 GHz DSSS channel frequency plan -
  https://www.ieee802.org/11/Documents/DocumentArchives/1998_docs/801612B-text-for-24-GHz-standard-Micrilor.PDF
- IEEE 802.11 working-group archive: 5 GHz OFDM channel numbering -
  https://www.ieee802.org/11/Documents/DocumentArchives/1999_docs/9088bisA_%20Wireless%20Access%20Method%20on%20Physical%20Spec.pdf
- Wi-Fi Alliance press release: Wi-Fi CERTIFIED 7 -
  https://www.globenewswire.com/news-release/2024/01/08/2805409/0/en/Wi-Fi-Alliance-introduces-Wi-Fi-CERTIFIED-7.html
- Rohde & Schwarz white paper hosted by IEEE Denver: IEEE 802.11be technology
  introduction -
  https://ieee-denver.org/wp-content/uploads/sites/23/2022/06/IEEE-802-11be-technology-introduction_wp_en_3683-4026-52_v0100.pdf
- Linux ath12k patch discussion citing IEEE Std 802.11ax-2021 Table E-4 for
  6 GHz channel 2 at 5935 MHz -
  https://lists.infradead.org/pipermail/ath12k/2024-March/001785.html
- Apple Developer Documentation: Swift Charts `AreaPlot` -
  https://developer.apple.com/documentation/charts/areaplot
- Apple Developer Documentation: Swift Charts `LinePlot` -
  https://developer.apple.com/documentation/charts/lineplot
