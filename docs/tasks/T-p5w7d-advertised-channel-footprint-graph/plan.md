# Advertised Channel Footprint Graph Plan

## Metadata

- **ID**: T-p5w7d
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Not Started
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-h8q4v](../../analysis/AN-h8q4v-advertised-channel-footprint-graph-analysis.md)
- **Requirements**: [FR-b2x9k](../../requirements/FR-b2x9k-advertised-channel-footprint-graph.md), [FR-q6v8n](../../requirements/FR-q6v8n-channel-footprint-copy-and-help.md), [FR-54hux](../../requirements/FR-54hux-wifi-channel-frequency-model.md), [FR-q9x2p](../../requirements/FR-q9x2p-privacy-mode-sensitive-display-redaction.md), [NFR-ubj4m](../../requirements/NFR-ubj4m-visual-verification-confidence.md)
- **Related ADRs**: [ADR-r6m3q](../../adr/ADR-r6m3q-advertised-footprint-rendering-semantics.md), [ADR-c9d2f](../../adr/ADR-c9d2f-non-spectrum-footprint-language.md), [ADR-1ovcg](../../adr/ADR-1ovcg-frequency-first-channel-model.md)
- **Tasks**: [T-p5w7d design](design.md), [T-w8n4f](../T-w8n4f-channel-footprint-copy-and-help/design.md), [T-n7fw0](../T-n7fw0-wifi-channel-frequency-model/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Phases

### Phase 1: Domain Model Prerequisites

Status: Not Started.

1. Complete the frequency-first channel model from T-n7fw0 enough to provide
   scan-local missing-BSSID identity, MHz segment bounds, explicit segments,
   parsed puncturing state when available, and unknown-state provenance.
2. Add channel-footprint graph entities with MHz segment bounds.
3. Add uncertainty states for unknown width, ambiguous wide center, invalid
   channel, unknown band, and not-exposed-by-API details.
4. Add privacy-safe tooltip/detail value generation.

### Phase 2: Compatibility and Copy Integration

Status: Not Started.

1. Depend on T-w8n4f for final localized graph copy and help text.
2. Replace graph-facing "Channel Occupancy" and "Estimated occupied channels"
   copy using T-w8n4f-approved strings.
3. Keep temporary internal compatibility wrappers only where needed to avoid a
   broad rename.
4. Update accessibility formatting tests that belong to graph entity output.

### Phase 3: Trapezoid Rendering

Status: Not Started.

1. Implement the default trapezoid renderer over MHz coordinates.
2. Add channel axis labels positioned by center frequency.
3. Highlight the primary 20 MHz segment.
4. Add overlap opacity and selected/strong-signal z-order, plus connected
   z-order only while Privacy Mode is inactive.
5. Add known puncturing visual treatment.
6. Add keyboard-reachable detail rows or overlays, stable focus order, visible
   focus, non-hover detail access, and keyboard-only plus VoiceOver validation.
   Use Accessibility Inspector only as supplemental static-tree validation.
7. Disable connected-state entity emphasis while Privacy Mode is active.

### Phase 4: Optional Mountain Mode

Status: Not Started.

1. Decide whether the existing raised-cosine view remains as an optional mode.
2. If retained, migrate its domain to MHz and its copy to schematic footprint
   language.
3. If removed, delete obsolete channel-number-domain curve tests.

### Phase 5: Validation

Status: Not Started.

1. Run unit tests for graph model generation.
2. Run localization formatting tests.
3. Build and launch fixture mode.
4. Visually inspect 2.4 GHz, 5 GHz, 6 GHz, unknown width, and dense-overlap
   fixture states.
5. Verify privacy mode does not expose raw SSID or BSSID in graph labels,
   details, accessibility, screenshots, logs, or exports.

## Acceptance Criteria

- Pending - `swift test` succeeds.
- Pending - Fixture visual verification confirms MHz-based shape placement.
- Pending - 5 GHz primary channel 36 / 80 MHz renders from 5170 MHz through
  5250 MHz.
- Pending - Public UI copy uses footprint terminology.
- Pending - Graph accessibility describes advertised footprint, not live
  spectrum or utilization.
- Pending - 2.4 GHz, 5 GHz, and 6 GHz BSSs are separated by tabs, sections, or
  a clearly labeled band control.
- Pending - Normal mode visually verifies connected and selected BSS emphasis
  without hiding weaker overlapping BSSs.
- Pending - 2.4 GHz channel 1/6/11 fixture shows overlap based on MHz ranges.
- Pending - Known 80+80 fixture input renders as two separate shapes.
- Pending - Known punctured fixture input visually distinguishes the punctured
  20 MHz subchannel, or the case is explicitly blocked until parsed fixture data
  exists.
- Pending - Unknown width and ambiguous wide center render without fake wide
  shapes.
- Pending - RSSI clamp preserves exact dBm details.
- Pending - Required tooltip/detail fields are present.
- Pending - Privacy Mode does not reveal raw SSID/BSSID or connected BSS
  identity through graph styling, ordering, tooltip, accessibility, copy/export,
  screenshots, logs, or debug bundles.
- Pending - Keyboard-only and VoiceOver validation proves graph details are
  reachable without hover. Accessibility Inspector validation may supplement
  this by checking the static accessibility tree.

## Validation Log

- N/A - Implementation not started.

## External References

- [T-p5w7d design](design.md)
