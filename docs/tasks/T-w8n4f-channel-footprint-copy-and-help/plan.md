# Channel Footprint Copy and Help Plan

## Metadata

- **ID**: T-w8n4f
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Not Started
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-z3k9m](../../analysis/AN-z3k9m-channel-footprint-language-analysis.md)
- **Requirements**: [FR-q6v8n](../../requirements/FR-q6v8n-channel-footprint-copy-and-help.md), [FR-b2x9k](../../requirements/FR-b2x9k-advertised-channel-footprint-graph.md)
- **Related ADRs**: [ADR-c9d2f](../../adr/ADR-c9d2f-non-spectrum-footprint-language.md), [ADR-r6m3q](../../adr/ADR-r6m3q-advertised-footprint-rendering-semantics.md)
- **Tasks**: [T-w8n4f design](design.md), [T-p5w7d](../T-p5w7d-advertised-channel-footprint-graph/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Phases

### Phase 1: Copy Finalization

Status: Not Started.

1. Decide whether this graph uses "チャネル" or "チャンネル" in Japanese.
2. Confirm final English and Japanese titles, notes, tooltip labels, and help
   paragraphs from FR-q6v8n.
3. Confirm whether help appears as a popover, disclosure section, or dedicated
   help panel.

### Phase 2: Localization

Status: Not Started.

1. Add manual string catalog keys.
2. Add generated symbol accessors when needed.
3. Update English `.strings` output if the project continues to maintain
   generated resource files.
4. Update Japanese `.strings` output if the project continues to maintain
   generated resource files.

### Phase 3: UI Integration

Status: Not Started.

1. Replace visible graph title and axis copy.
2. Add inline note.
3. Add tooltip/detail copy.
4. Add help content.
5. Update accessibility values.

### Phase 4: Verification

Status: Not Started.

1. Run localization formatting tests.
2. Run privacy-mode string tests.
3. Run full unit tests.
4. Launch fixture mode and inspect English and Japanese copy where practical.
5. Confirm no graph-facing UI string uses occupancy terminology.

## Acceptance Criteria

- Pending - All required English and Japanese strings exist.
- Pending - User-facing graph copy uses footprint terminology.
- Pending - Help text explains advertised footprint, RSSI, primary channel, 2.4
  GHz overlap, and utilization differences.
- Pending - Localization tests pass.
- Pending - Privacy-mode tests pass.
- Pending - Tooltip labels are localized in both English and Japanese,
  including primary channel, primary center frequency, wide-channel center
  frequency, unknown values, and data source.
- Pending - A visible or discoverable note states that the graph is not a live
  spectrum view.
- Pending - Tooltip/details include every required field label and the
  advertised-footprint note.
- Pending - Uncertainty labels and values are localized for every graph
  uncertainty state.
- Pending - Accessibility terminology matches visible footprint terminology.
- Pending - Placeholder-leak tests pass for the new keys.
- Pending - Negative terminology checks confirm graph-facing copy does not use
  occupancy, utilization, traffic, or congestion except in explicit cautionary
  explanations.

## Validation Log

- N/A - Implementation not started.

## External References

- [T-w8n4f design](design.md)
