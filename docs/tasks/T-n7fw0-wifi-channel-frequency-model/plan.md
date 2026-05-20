# Wi-Fi Channel Frequency Model Plan

## Metadata

- **ID**: T-n7fw0
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Not Started
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-n42fv](../../analysis/AN-n42fv-wifi-channel-frequency-modeling.md)
- **Requirements**: [FR-54hux](../../requirements/FR-54hux-wifi-channel-frequency-model.md), [FR-cf9il](../../requirements/FR-cf9il-target-ui-analysis-surface.md)
- **Related ADRs**: [ADR-1ovcg](../../adr/ADR-1ovcg-frequency-first-channel-model.md), [ADR-esxfh](../../adr/ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-n7fw0 design](design.md), [T-k7p9x](../T-k7p9x-channel-occupancy-curves/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Phases

### Phase 1: Model and Conversion Tests

Status: Not Started.

1. Add `WiFiDataSource`, `ChannelSegment`, `WiFiBSSIdentity`, and graph-ready
   model types in `BeaconTraceCore`, split into separate Swift files.
2. Add a pure channel-frequency converter.
3. Add tests for 2.4 GHz, 5 GHz, 6 GHz, invalid channels, 2.4 GHz channel 14,
   and 6 GHz channel 2 special handling.
4. Add tests proving channel numbers are labels and MHz values drive ranges.
5. Add scan-local missing-BSSID identity tests that prove same-SSID nil-BSSID
   observations survive deduplication and graph normalization.

### Phase 2: Segment Derivation

Status: Not Started.

1. Add a segment builder for primary-only, explicit center, and safe block-table
   derivation.
2. Add 5 GHz 40/80/160 MHz block tests.
3. Add 6 GHz 20/80/160 MHz examples.
4. Add tests that reject unsafe derivation for 2.4 GHz 40 MHz, 6 GHz 320 MHz,
   80+80 scalar synthesis, and puncturing inference.
5. Preserve `.derived` provenance for standards-derived values.
6. Add pure explicit-segment tests for 80+80 and puncturing with exact centers,
   ranges, widths, `isPunctured`, and provenance.
7. Add exact uncertainty tests for `.unknownWidth`, `.ambiguousWideCenter`,
   `.unknownBand`, and `.invalidPrimaryChannel`.

### Phase 3: CoreWLAN and IE Integration

Status: Not Started.

1. Update CoreWLAN conversion to populate the new model while preserving current
   `WiFiNetwork` compatibility.
2. Carry `noiseMeasurement` into the model.
3. Split IE parsing into security and channel-operation parse results.
4. Add fixture-backed parser tests for any channel-operation fields implemented
   in this loop.
5. Keep unsupported or malformed IE values unknown.
6. Add malformed IE and parser-safety tests proving raw IE bytes, hex dumps,
   vendor payloads, and SSID IE contents do not enter long-lived models or
   diagnostics.
7. Add precedence tests for parsed channel-operation data conflicting with
   CoreWLAN scalar width while existing security parsing remains unchanged.

### Phase 4: Chart Migration

Status: Not Started.

1. Update `ChannelOccupancyModel` to use MHz segment domains.
2. Update the channel chart x-scale to MHz.
3. Add channel-number axis labels or callouts by mapping known channel centers.
4. Preserve connected AP highlighting and privacy-mode display behavior.
5. Validate that 5 GHz channel 36 / 80 MHz renders 5170...5250 MHz.
6. Update existing fixture/chart tests for 2.4 GHz 40 MHz and current 5/6 GHz
   wide-channel fixture rows.
7. Add privacy sentinel tests for chart labels, legends, accessibility strings,
   copy/export output, and diagnostics.
8. Add hostile SSID display/export sanitizer tests.
9. Add a utilization fixture with RSSI `-50` and channel utilization `0.7`,
   asserting utilization is exposed as a separate metric and does not affect
   RSSI-driven graph height, color, or sorting.

### Phase 5: Validation and Closure

Status: Not Started.

1. Run Swift tests with full Xcode developer directory when needed.
2. Run fixture app verification.
3. Inspect 2.4 GHz, 5 GHz, and 6 GHz fixture channel charts visually.
4. Confirm no raw SSID, BSSID, or IE bytes are logged in validation output.
5. Update TDL status and validation log.
6. Commit with GCM-generated Conventional Commit messages.

## Acceptance Criteria

- Pending - `swift test` succeeds.
- Pending - Channel conversion tests cover 2.4 GHz, 5 GHz, 6 GHz, and invalid
  inputs.
- Pending - 6 GHz channel 2 tests prove it maps to 5935 MHz when supported, or
  remains unknown, and is never mapped to 5960 MHz by the regular formula.
- Pending - Segment tests prove primary channel 36 / 80 MHz maps to
  5170...5250 MHz and is not centered at 5180 MHz.
- Pending - Unsafe derivation tests prove unknown/ambiguous states are preserved.
- Pending - Duplicate SSID / separate BSSID tests prove BSS-level separation.
- Pending - Same-SSID / nil-BSSID tests prove scan-local identities avoid
  SSID-only merging without persistence or rendering.
- Pending - Explicit 80+80 and puncturing tests prove exact segment preservation.
- Pending - Parser safety tests prove malformed IEs become unknown without raw
  payload retention or logs.
- Pending - Privacy sentinel tests prove raw identity and IE values do not appear
  in graph, accessibility, copy/export, logs, or diagnostics.
- Pending - Hostile SSID tests prove display/export sanitization.
- Pending - Channel utilization tests prove utilization is displayed or exposed
  separately from RSSI/channel width and does not alter RSSI-driven graph
  encoding.
- Pending - Fixture visual verification shows channel curves positioned by MHz
  while retaining channel-number labels.

## Validation Log

- Pending - No implementation validation has been run for this task.

## External References

- Apple Developer Documentation: `CWNetwork` -
  https://developer.apple.com/documentation/corewlan/cwnetwork
- Apple Developer Documentation: `CWChannel` -
  https://developer.apple.com/documentation/corewlan/cwchannel
- Apple Developer Documentation: `CWChannelWidth` -
  https://developer.apple.com/documentation/corewlan/cwchannelwidth
- IEEE 802.11 working-group archive: 2.4 GHz DSSS channel frequency plan -
  https://www.ieee802.org/11/Documents/DocumentArchives/1998_docs/801612B-text-for-24-GHz-standard-Micrilor.PDF
- IEEE 802.11 working-group archive: 5 GHz OFDM channel numbering -
  https://www.ieee802.org/11/Documents/DocumentArchives/1999_docs/9088bisA_%20Wireless%20Access%20Method%20on%20Physical%20Spec.pdf
- Rohde & Schwarz white paper hosted by IEEE Denver: IEEE 802.11be technology
  introduction -
  https://ieee-denver.org/wp-content/uploads/sites/23/2022/06/IEEE-802-11be-technology-introduction_wp_en_3683-4026-52_v0100.pdf
- Linux ath12k patch discussion citing IEEE Std 802.11ax-2021 Table E-4 for
  6 GHz channel 2 at 5935 MHz -
  https://lists.infradead.org/pipermail/ath12k/2024-March/001785.html
