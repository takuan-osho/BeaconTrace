# Frequency-First Channel Model

## Metadata

- **ID**: ADR-1ovcg
- **Type**: Architecture Decision Record
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Proposed
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-n42fv](../analysis/AN-n42fv-wifi-channel-frequency-modeling.md)
- **Requirements**: [FR-54hux](../requirements/FR-54hux-wifi-channel-frequency-model.md), [FR-cf9il](../requirements/FR-cf9il-target-ui-analysis-surface.md)
- **Related ADRs**: [ADR-esxfh](ADR-esxfh-native-analysis-surface-rendering.md), [ADR-ifyc8](ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-n7fw0](../tasks/T-n7fw0-wifi-channel-frequency-model/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

BeaconTrace's current channel occupancy chart was improved in T-k7p9x by using
Swift Charts function plots and raised-cosine curves. That work improved
readability, but the underlying channel block still uses channel-number
coordinates. AN-n42fv and FR-54hux show that this is insufficient for correct
wide-channel placement.

Wi-Fi channel numbers are human labels. A primary channel label such as 36
means the primary 20 MHz channel center is 5180 MHz in the 5 GHz band; it does
not mean an 80 MHz BSS should be centered at 5180 MHz. The 80 MHz block for
channels 36, 40, 44, and 48 is centered at 5210 MHz.

CoreWLAN also limits what BeaconTrace can know directly. Public `CWChannel`
exposes channel number, band, and width, but not center frequency, 320 MHz
details, non-contiguous segments, or puncturing. Information elements can
contain richer data, but BeaconTrace must parse and source it explicitly.

## Decision

BeaconTrace will move channel occupancy modeling to a frequency-first,
source-preserving model.

The decision has these parts:

1. MHz frequencies become the canonical coordinate system for channel graph
   domains, occupied ranges, overlap calculations, and curve sampling.
2. Channel numbers remain labels and source metadata.
3. BSS observations remain separate by BSSID when available; SSID is never the
   grouping key for graph entities.
4. The graph-authoritative shape is a list of `ChannelSegment` values, not a
   single width scalar.
5. Continuous 20, 40, 80, 160, and 320 MHz operation is represented as one
   segment when the center and width are known.
6. 80+80 MHz and other non-contiguous operation is represented as multiple
   segments.
7. Puncturing is represented by per-20 MHz segment state when parsed.
8. Every parsed or derived value carries provenance. Current CoreWLAN
   information-element data uses generic CoreWLAN IE provenance because the
   public API does not identify beacon versus probe-response origin.
9. Unknown values remain unknown in the model and UI rather than being silently
   guessed.
10. CoreWLAN remains the scan source; no private APIs or third-party Wi-Fi
    frameworks are introduced.
11. New raw BSS identities are private implementation identifiers and are never
    rendered, exported, logged, or used as privacy-mode display fallback.

## Consequences

| Consequence | Handling |
| --- | --- |
| Current channel-number block tests become obsolete | Replace them with MHz conversion and segment derivation tests. |
| The graph model becomes richer than CoreWLAN's `CWChannel` | Store CoreWLAN fields as source input, then normalize in BeaconTraceCore. |
| 320 MHz and puncturing may be unavailable on current macOS APIs | Model them as optional/unknown until parsed IE data proves them. |
| Some wide-center calculations are intentionally absent | Render primary-only or unknown-width state instead of false precision. |
| Chart labels need both frequency and channel context | Use frequency for scale, channel numbers for axis annotations and callouts. |
| Existing table fields still need simple width display | Preserve scalar advertised width as display/source metadata. |
| A full `WiFiBSS` entity could duplicate `WiFiNetwork` | Treat it as a projection or migrate existing model fields deliberately. |

## Rejected Alternatives

| Alternative | Reason rejected |
| --- | --- |
| Keep channel-number coordinates and adjust labels | Still misplaces wide channels and cannot handle 2.4 GHz overlap correctly. |
| Treat primary channel as wide-channel center | Explicitly wrong for common cases such as 5 GHz channel 36 / 80 MHz. |
| Group by SSID for graph simplification | Collapses multi-AP deployments and violates BSS-level analysis. |
| Convert every unknown width to 20 MHz without marking uncertainty | Hides missing data and misleads users about AP configuration. |
| Add private CoreWLAN or packet-capture dependencies | Increases App Review, privacy, and maintenance risk beyond the current app scope. |
| Wait for perfect Wi-Fi 7 API support before changing the model | The 20/40/80/160 MHz correctness issue exists now and should be fixed independently. |

## Implementation Contract

1. Frequency conversion and segment derivation live in `BeaconTraceCore`.
2. SwiftUI views consume normalized graph models and must not parse IEs or run
   CoreWLAN calls.
3. Source precedence is explicit: parsed IE details, CoreWLAN scan fields,
   then safe standards-derived fallback.
4. Derivation functions return `nil` or an unknown state when a block is
   ambiguous.
5. 2.4 GHz channel 14 is handled separately.
6. 2.4 GHz 40 MHz, 6 GHz 320 MHz, 80+80 MHz, and puncturing are not inferred
   from scalar width alone.
7. Tests use fixture values and must not require local Wi-Fi hardware.
8. Logging and test output must not leak raw SSID, BSSID, or IE payload bytes.
9. The implementation preserves current privacy-mode behavior when displaying
   identifiers.
10. Documentation and commit messages for the implementation reference
    `FR-54hux` and `ADR-1ovcg`.
11. Parser models and errors expose only whitelisted normalized fields. Raw IE
    `Data`, hex dumps, vendor payloads, and SSID IE contents are not retained in
    long-lived models or diagnostics.
12. SSID presentation and export paths sanitize attacker-controlled SSID strings
    for control characters, line breaks, bidi controls, overlong values, and
    spreadsheet formula prefixes.
13. Release review must re-check App Store privacy answers and privacy artifacts
    if scan-derived fields ever leave the device through analytics, cloud sync,
    sharing, or debug bundles.

## External References

- Apple Developer Documentation: `CWChannel` -
  https://developer.apple.com/documentation/corewlan/cwchannel
- Apple Developer Documentation: `CWChannelWidth` -
  https://developer.apple.com/documentation/corewlan/cwchannelwidth
- IEEE 802.11 working-group archive: 2.4 GHz DSSS channel frequency plan -
  https://www.ieee802.org/11/Documents/DocumentArchives/1998_docs/801612B-text-for-24-GHz-standard-Micrilor.PDF
- IEEE 802.11 working-group archive: 5 GHz OFDM channel numbering -
  https://www.ieee802.org/11/Documents/DocumentArchives/1999_docs/9088bisA_%20Wireless%20Access%20Method%20on%20Physical%20Spec.pdf
- Wi-Fi Alliance press release: Wi-Fi CERTIFIED 7 -
  https://www.globenewswire.com/news-release/2024/01/08/2805409/0/en/Wi-Fi-Alliance-introduces-Wi-Fi-CERTIFIED-7.html
- Rohde & Schwarz white paper hosted by IEEE Denver: IEEE 802.11be technology
  introduction -
  https://ieee-denver.org/wp-content/uploads/sites/23/2022/06/IEEE-802-11be-technology-introduction_wp_en_3683-4026-52_v0100.pdf
- Apple Developer: App privacy details on the App Store -
  https://developer.apple.com/app-store/app-privacy-details/
