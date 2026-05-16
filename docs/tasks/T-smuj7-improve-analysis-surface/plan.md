# Improve Analysis Surface Plan

## Metadata

- **ID**: T-smuj7
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: N/A - Not yet assigned
- **Status**: Not Started
- **Date**: 2026-05-16

## Links

- **Analysis**: [AN-e3s2i](../../analysis/AN-e3s2i-target-ui-ux-gap-analysis.md)
- **Requirements**: [FR-cf9il](../../requirements/FR-cf9il-target-ui-analysis-surface.md), [NFR-ubj4m](../../requirements/NFR-ubj4m-visual-verification-confidence.md)
- **Related ADRs**: [ADR-esxfh](../../adr/ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-smuj7 design](design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Phases

### Phase 1: TDL Closure and Adversarial Review

1. Create FR, NFR, ADR, design, and plan documents from AN-e3s2i.
2. Update AN-e3s2i and docs README links.
3. Run adversarial review with multiple personas:
   - macOS SwiftUI engineer
   - Wi-Fi analyzer product reviewer
   - QA and visual regression reviewer
   - privacy and security reviewer
4. Apply accepted review findings before implementation.
5. Commit the TDL document set.

### Phase 2: Presentation Models

1. Add signal-quality and analysis presentation models.
2. Add unit tests for RSSI conversion, ordering, empty data, hidden SSIDs, and
   connected AP modeling.
3. Commit the tested model layer.

### Phase 3: First Improvement Loop

1. Fix chart panel containment.
2. Add a minimal band-specific channel-overlap view.
3. Add signal-quality bars and connected AP emphasis to the table without
   regressing sorting.
4. Improve summary and scan-state distinction enough to avoid confusing fresh,
   scanning, stale, and failed states.
5. Build, test, launch, and inspect BeaconTrace with fixture-first visual
   evidence.
6. Commit the first improvement loop.

### Phase 4: Channel Occupancy Redesign

1. Refine the channel-overlap view after first-loop validation.
2. Verify channel width, overlap, RSSI strength, hidden SSIDs, and connected APs.
3. Compare the result with the target UI.
4. Commit the channel visualization improvement.

### Phase 5: Interaction and Loop Closure

1. Add panel-local band controls or an equivalent clear interaction model.
2. Add selected-network cross-highlighting if static readability is stable.
3. Re-run the target UI comparison.
4. If the app still does not improve enough, create a follow-up TDL gap
   analysis and loop back through requirements, task planning, implementation,
   build, run, and comparison.
5. Mark this task completed only after tests, launch verification, and visual
   inspection show the app is both functional and meaningfully closer to the
   target UI.

## Acceptance Criteria

- Not Started - FR-cf9il and NFR-ubj4m are linked from a task and ADR.
- Not Started - Adversarial review has been completed and review outcomes are
  reflected in this task or rejected with rationale.
- Not Started - `swift test` succeeds after implementation.
- Not Started - `./script/build_and_run.sh --verify` succeeds after
  implementation.
- Not Started - Browser inspection of the target UI and Computer Use inspection
  of BeaconTrace have been run in the final comparison cycle.
- Not Started - Visual evidence uses fixture data for stored artifacts; real
  Wi-Fi inspection remains local-only and does not record raw identifiers.
- Not Started - The first loop includes chart containment and minimal
  channel-overlap visualization, not only table polish.
- Not Started - Remaining visual or functional gaps are either fixed or captured
  in a new TDL analysis document before stopping.

## External References

- N/A - Derived from local analysis AN-e3s2i.
