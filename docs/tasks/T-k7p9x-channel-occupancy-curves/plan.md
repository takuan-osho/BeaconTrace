# Channel Occupancy Curves Plan

## Metadata

- **ID**: T-k7p9x
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: CodeRabbit and Copilot automated review; maintainer review via PR #2
- **Status**: Completed
- **Date**: 2026-05-17

## Links

- **Analysis**: [AN-e3s2i](../../analysis/AN-e3s2i-target-ui-ux-gap-analysis.md)
- **Requirements**: [FR-cf9il](../../requirements/FR-cf9il-target-ui-analysis-surface.md), [NFR-ubj4m](../../requirements/NFR-ubj4m-visual-verification-confidence.md)
- **Related ADRs**: [ADR-esxfh](../../adr/ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-k7p9x design](design.md), [T-smuj7](../T-smuj7-improve-analysis-surface/design.md)
- **Issue**: N/A - No issue linked
- **PR**: [#2](https://github.com/takuan-osho/BeaconTrace/pull/2)

## Phases

### Phase 1: API and TDL Setup

Status: Completed.

1. Completed - Verify Swift Charts `AreaPlot` and `LinePlot` function-plot API
   availability through Sosumi.
2. Completed - Create a follow-up TDL task for channel occupancy curves.
3. Completed - Raise the local package and bundle minimum macOS target to 15.

### Phase 2: Model and Rendering

Status: Completed.

1. Completed - Add a raised-cosine signal estimate to `ChannelOccupancyModel`.
2. Completed - Replace channel interval bars with `AreaPlot` and `LinePlot`.
3. Completed - Build and repair compile issues.
4. Completed - Validate fixture UI readability and iterate.

### Phase 3: Closure

Status: Completed.

1. Completed - Run unit tests.
2. Completed - Launch fixture app and inspect the visual result.
3. Completed - Commit cohesive changes with a generated Conventional Commit
   message.
4. Completed - Mark this plan completed with the validation log.

## Acceptance Criteria

- Completed - `swift test` succeeds.
- Completed - `./script/build_and_run.sh --verify-fixture` succeeds.
- Completed - Fixture visual inspection shows channel overlap as readable
  translucent raised-cosine curves.
- Completed - The connected AP remains distinguishable in the channel chart.

## Validation Log

- 2026-05-17 - Confirmed via Sosumi that `AreaPlot` and `LinePlot` function
  plots are macOS 15+ Swift Charts APIs.
- 2026-05-17 - Added raised-cosine occupancy functions, function-plot chart
  rendering, legend chips, and macOS 15 package/bundle minimums.
- 2026-05-17 - Verified
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test` with
  15 passing Swift Testing tests.
- 2026-05-17 - Verified `./script/build_and_run.sh --verify-fixture`, then
  launched fixture mode and inspected BeaconTrace through Computer Use.
- 2026-05-17 - Iterated after visual checks: moved peak labels out of the chart
  to avoid SwiftUI constraint churn, replaced the segmented chart-band picker
  with stable buttons, and verified 2.4 GHz, 5 GHz, and 6 GHz chart switching.
- 2026-05-17 - Applied review fixes for selected-state accessibility, strong
  RSSI clipping, poor-network legend coverage, and duplicate chart accessibility
  exposure.

## External References

- Apple Developer Documentation: Swift Charts `AreaPlot` -
  https://developer.apple.com/documentation/Charts/AreaPlot
- Apple Developer Documentation: Swift Charts `LinePlot` -
  https://developer.apple.com/documentation/Charts/LinePlot
