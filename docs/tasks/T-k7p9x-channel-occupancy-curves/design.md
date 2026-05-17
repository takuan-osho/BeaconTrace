# Channel Occupancy Curves

## Metadata

- **ID**: T-k7p9x
- **Type**: Task Design
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: CodeRabbit and Copilot automated review; maintainer review via PR #2
- **Status**: Completed
- **Date**: 2026-05-17

## Links

- **Analysis**: [AN-e3s2i](../../analysis/AN-e3s2i-target-ui-ux-gap-analysis.md)
- **Requirements**: [FR-cf9il](../../requirements/FR-cf9il-target-ui-analysis-surface.md), [NFR-ubj4m](../../requirements/NFR-ubj4m-visual-verification-confidence.md)
- **Related ADRs**: [ADR-esxfh](../../adr/ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-k7p9x plan](plan.md), [T-smuj7](../T-smuj7-improve-analysis-surface/design.md)
- **Issue**: N/A - No issue linked
- **PR**: [#2](https://github.com/takuan-osho/BeaconTrace/pull/2)

## Objective

Replace the first-loop channel occupancy interval bars with a native Swift
Charts curve view that makes channel center, width, RSSI, and overlap easier to
read at a glance.

## Proposed Design

The chart will render one estimated spectral lobe per visible network in the
selected band. The lobe is not regulatory-grade spectrum analysis; it is a
readability model derived from scan metadata.

Each `ChannelOccupancyModel` exposes:

- occupied channel domain
- RSSI noise floor baseline
- raised-cosine estimated signal function

Swift Charts renders each network with:

- `AreaPlot` for translucent filled occupancy
- `LinePlot` for the curve outline
- `RuleMark` at the primary channel
- `PointMark` at the RSSI peak
- legend chips below the plot for the connected AP and strongest visible APs

The package deployment target is raised to macOS 15 because `AreaPlot` and
`LinePlot` function plots are macOS 15+ APIs.

The band selector uses small SwiftUI buttons instead of a segmented picker.
Fixture verification showed `NSSegmentedCell`-backed switching could trigger
AppKit constraint churn while function plots were being replaced.

## Test Design

Add deterministic model tests for the raised-cosine channel curve:

1. The domain matches the estimated channel block.
2. The peak equals the network RSSI at the primary channel.
3. Domain edges fall to the shared noise floor.
4. Values rise toward the primary channel from either side.

## Implementation Notes

The existing `BarMark` interval view remains conceptually covered by
`ChannelOccupancyModel` tests. Visual verification must use fixture data to
avoid recording real local SSIDs or BSSIDs.

## Commit Traceability

Implementation commits for this task should reference:

- `Implements: FR-cf9il`
- `Verifies: NFR-ubj4m`
- `Related ADR: ADR-esxfh`
- `Task: T-k7p9x`

## External References

- Apple Developer Documentation: Swift Charts `AreaPlot` -
  https://developer.apple.com/documentation/Charts/AreaPlot
- Apple Developer Documentation: Swift Charts `LinePlot` -
  https://developer.apple.com/documentation/Charts/LinePlot
