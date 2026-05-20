# Wi-Fi Channel Frequency Model

## Metadata

- **ID**: FR-54hux
- **Type**: Functional Requirement
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Proposed
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-n42fv](../analysis/AN-n42fv-wifi-channel-frequency-modeling.md), [AN-e3s2i](../analysis/AN-e3s2i-target-ui-ux-gap-analysis.md)
- **Requirements**: [FR-cf9il](FR-cf9il-target-ui-analysis-surface.md)
- **Related ADRs**: [ADR-1ovcg](../adr/ADR-1ovcg-frequency-first-channel-model.md), [ADR-esxfh](../adr/ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-n7fw0](../tasks/T-n7fw0-wifi-channel-frequency-model/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

BeaconTrace currently renders channel occupancy from `ChannelInfo.block`, a
channel-number-domain approximation. AN-n42fv shows that this is not sufficient
for correct Wi-Fi channel-width visualization because channel numbers are labels
and the graph position must be calculated from MHz frequencies.

This requirement formalizes the data model and calculation behavior needed to
render nearby BSS channel occupancy without merging separate access points,
misplacing wide channels, or implying values that CoreWLAN and parsed
information elements did not provide.

## Functional Scope

BeaconTrace must provide:

1. A BSS-scoped observation model that uses BSSID as the primary identity when
   available and never merges separate BSSIDs merely because they share an SSID.
2. A frequency-first channel model where MHz values drive graph domains,
   occupied ranges, overlap calculations, and channel-width placement.
3. Channel numbers retained as source metadata and UI labels.
4. A primary 20 MHz segment for each channel-known BSS.
5. One or more occupied channel segments for continuous, non-contiguous, and
   punctured operation.
6. Provenance for values obtained from CoreWLAN scalar fields, CoreWLAN
   information elements, explicitly sourced beacon/probe-response information
   elements, or standards-derived fallback logic.
7. Unknown-value behavior that degrades to primary-only rendering or explicit
   "width unknown" UI state instead of over-inference.
8. A normalized graph model that can be rendered by Swift Charts or an isolated
   custom drawing view without re-running CoreWLAN or IE parsing in view code.
9. Deterministic unit tests for conversion, segment derivation, unknown fallback,
   and BSS identity behavior.

## Required Data Fields

The implementation model must be able to represent these values, although the
final Swift type names may follow existing BeaconTrace naming:

| Field | Requirement |
| --- | --- |
| `ssid` | Optional attacker-controlled display string. Must not be used as the BSS grouping key and must be sanitized for UI, accessibility, CSV, copy, and diagnostics. |
| `bssid` | Optional source value because CoreWLAN exposes `CWNetwork.bssid` as optional. Required for true BSS identity when available. |
| `band` | 2.4 GHz, 5 GHz, 6 GHz, or unknown. |
| `primaryChannelNumber` | Optional or invalid-aware channel label. `0` must not be treated as a valid channel. |
| `primaryCenterFrequencyMHz` | Optional MHz value. Derived from channel and band only when safe. |
| `advertisedChannelWidthMHz` | Optional scalar width for display and source compatibility. |
| `wideChannelCenterFrequencyMHz` | Optional center of a continuous wide segment when parsed or safely derived. |
| `channelSegments` | Graph-authoritative occupied segments. This must support multiple segments. |
| `primarySegment` | The primary 20 MHz segment, if known. |
| `rssiDbm` | Optional RSSI in dBm. Must not be confused with utilization. |
| `noiseDbm` | Optional noise in dBm. |
| `channelUtilization` | Optional busy-time ratio. Must be rendered as a separate metric from RSSI and width. |
| `securitySummary` | Existing security model or a summary wrapper derived from it. |
| `dataSources` | Set of source markers including CoreWLAN scalar fields, CoreWLAN information elements, explicitly sourced beacon/probe-response IEs, and derived. |

## Calculation Rules

### Source Precedence

1. Prefer explicit parsed information-element fields when they describe wide
   center frequency, segment indices, 80+80 segments, BSS Load, or puncturing.
2. Use CoreWLAN for BSSID, SSID, RSSI, noise, channel number, band, and the
   CoreWLAN-reported scalar width.
3. Use standards-derived channel/frequency conversion only when the band and
   channel number make the result unambiguous.
4. Mark all standards-derived values with `.derived` provenance.
5. Treat conflicting parsed/CoreWLAN values as data-quality issues and prefer
   preserving both source context over silently overwriting fields.
6. When the only IE source is `CWNetwork.informationElementData`, provenance
   must say CoreWLAN information elements, not beacon-only or probe-only.

### Frequency Conversion

1. 2.4 GHz channels 1 through 13 map to `2407 + 5 * channel` MHz.
2. 2.4 GHz channel 14 maps to 2484 MHz and must be treated as special.
3. 5 GHz channel center fallback uses `5000 + 5 * channel` MHz.
4. 6 GHz channel center fallback must be table- or operating-class-aware.
   The regular sequence uses `5950 + 5 * channel` MHz, but channel 2 is a
   special 5935 MHz case and must not be mapped to 5960 MHz.
5. If the implementation does not support a 6 GHz channel or operating class,
   it must return unknown rather than applying an overbroad formula.
6. These formulas do not assert regional legality. Regional support must come
   from CoreWLAN supported-channel or country-code data if needed.

### Segment Derivation

1. A 20 MHz BSS with known primary center produces one 20 MHz primary segment:
   `leftMHz = primaryCenter - 10`, `rightMHz = primaryCenter + 10`.
2. If an explicit wide center and continuous width are known, the continuous
   occupied segment uses:
   `leftMHz = wideCenter - width / 2`,
   `rightMHz = wideCenter + width / 2`.
3. If wide center is unknown, BeaconTrace may derive 40, 80, or 160 MHz
   continuous blocks only when a band-specific valid block table contains the
   primary exactly once.
4. 2.4 GHz 40 MHz must not be derived from primary channel plus width alone.
   A parsed secondary-channel offset or equivalent source is required.
5. 320 MHz must be modeled but not inferred from primary channel alone in the
   first implementation loop. A parsed EHT source or explicit center is required.
6. 80+80 MHz and other non-contiguous operation must be represented as multiple
   `ChannelSegment` values rather than a single scalar width.
7. Puncturing must be represented as per-20 MHz segment state when parsed. It
   must not be guessed from overlap, RSSI, or channel count.

## Acceptance Criteria

1. A 5 GHz primary channel 36 / 80 MHz BSS must render an 80 MHz occupied
   segment from 5170 MHz to 5250 MHz, centered at 5210 MHz.
2. The same BSS must retain primary channel 36 and primary center 5180 MHz as
   labels/source metadata.
3. BeaconTrace must not render that 80 MHz BSS as an 80 MHz shape centered at
   5180 MHz.
4. A 5 GHz 80+80 MHz BSS must produce two graph segments rather than one
   synthetic 160 MHz segment.
5. A punctured 80, 160, or 320 MHz BSS must preserve punctured 20 MHz
   subsegments when puncturing data is available.
6. A BSS with unknown width but known primary channel must render one primary
   20 MHz segment and expose `.unknownWidth` uncertainty.
7. A BSS with known wide width but ambiguous wide center must render one primary
   20 MHz segment and expose `.ambiguousWideCenter` uncertainty.
8. A BSS with unknown band or invalid primary channel must not produce a fake
   occupied range.
9. RSSI must remain a dBm value and may control graph height, opacity, or color.
   It must not be labeled as traffic or congestion.
10. Channel utilization, when available, must be modeled and displayed separately
   from RSSI and channel width.
11. Two networks with the same SSID and different BSSIDs must remain separate
    observations and separate graph entities.
12. Two scan results with missing BSSID must not be merged only by SSID. They
    may share a display label but require scan-snapshot-scoped opaque
    observation identity.
13. Existing security parsing and display must remain compatible with the new
    BSS channel model.
14. The normalized graph model must be testable without CoreWLAN hardware and
    without rendering SwiftUI views.
15. Tests must cover at least 2.4 GHz channels 1, 6, 11, 13, and 14; 5 GHz
    channels 36, 40, 44, 48; 5 GHz primary 36 / 80 MHz; 5 GHz 80+80; 6 GHz 20
    and 80 MHz examples; 6 GHz channel 2 special handling; unknown width; and
    duplicate SSID / separate BSSID.
16. Tests must prove same-SSID, nil-BSSID observations survive deduplication and
    graph normalization as separate scan-local observations.
17. Tests must prove explicit 80+80 and punctured segment inputs preserve exact
    centers, widths, lower/upper MHz bounds, `isPunctured`, and provenance.
18. Tests must prove parsed channel-operation data can take precedence over
    conflicting CoreWLAN scalar width while preserving source context and
    existing security parsing.
19. Privacy-mode tests must cover graph labels, chart legends, accessibility
    strings, copy/export paths, and diagnostics for raw BSSID/SSID/IE sentinel
    absence.
20. SSID display/export tests must cover control characters, newlines, bidi
    controls, overlong values, and spreadsheet-formula prefixes.

## Non-Goals

| Non-goal | Reason |
| --- | --- |
| Passive packet capture | This requirement works from CoreWLAN scan data and parsed scan IEs only. |
| Regulatory compliance enforcement | BeaconTrace may display available/support data, but it is not a channel-planning certification tool. |
| Inferring traffic congestion from RSSI | RSSI is signal strength, not busy time. |
| Perfect Wi-Fi 7 support from CoreWLAN alone | CoreWLAN does not currently expose all 320 MHz, 80+80, or puncturing detail through `CWChannelWidth`. |
| Adding third-party Wi-Fi or charting frameworks | Project policy and ADR-ifyc8 keep the app native and dependency-light. |
| Replacing the whole scan pipeline | This requirement refines the data model and graph input, not the scan acquisition architecture. |

## Implementation Notes

- Preserve the existing `WiFiBand` cases unless a broader naming migration is
  explicitly justified.
- The current `NetworkObservationID` missing-BSSID fallback is SSID-derived, so
  it must be augmented or replaced for missing-BSSID graph identity before
  acceptance criterion 11 can pass.
- Avoid making `WiFiBSS` a sibling source of truth beside `WiFiNetwork` in the
  first implementation. Prefer adding frequency fields to the existing network
  model or using `WiFiBSS` only as a normalized projection.
- Prefer adding a new channel-domain model alongside `ChannelInfo` before
  removing old fields, so existing table and chart behavior can be migrated
  safely.
- Keep channel parsing and graph normalization in `BeaconTraceCore`.
- Keep SwiftUI views as consumers of normalized graph data.
- Add fixture-driven tests before using real local scan data as evidence.
- Do not store or log raw IE bytes, hex dumps, SSID IE contents, BSSID values,
  or per-network payloads in parser errors, validation output, test failures, or
  diagnostics.
- If any future feature sends scan-derived data off-device, update App Store
  privacy answers, privacy policy, and release artifacts before release.

## External References

- Apple Developer Documentation: `CWNetwork` -
  https://developer.apple.com/documentation/corewlan/cwnetwork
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
- Apple Developer: App privacy details on the App Store -
  https://developer.apple.com/app-store/app-privacy-details/
