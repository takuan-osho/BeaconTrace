# Improve Analysis Surface Plan

## Metadata

- **ID**: T-smuj7
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: N/A - Not yet assigned
- **Status**: Completed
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

Status: Completed.

1. Completed - Create FR, NFR, ADR, design, and plan documents from AN-e3s2i.
2. Completed - Update AN-e3s2i and docs README links.
3. Completed - Run adversarial review with multiple personas:
   - macOS SwiftUI engineer
   - Wi-Fi analyzer product reviewer
   - QA and visual regression reviewer
   - privacy and security reviewer
4. Completed - Apply accepted review findings before implementation.
5. Completed - Commit the TDL document set.

### Phase 2: Presentation Models

Status: Completed.

1. Completed - Add signal-quality and analysis presentation models.
2. Completed - Add unit tests for RSSI conversion, ordering, empty data,
   connected AP modeling.
3. Completed - Commit the tested model layer.

### Phase 3: First Improvement Loop

Status: Completed.

1. Completed - Fix chart panel containment.
2. Completed - Add a minimal band-specific channel-overlap view.
3. Completed - Add signal-quality bars and connected AP emphasis to the table
   without regressing sorting.
4. Completed - Improve summary and scan-state distinction enough to avoid
   confusing fresh, scanning, stale, and failed states.
5. Completed - Build, test, launch, and inspect BeaconTrace with fixture-first visual
   evidence.
6. Completed - Commit the first improvement loop.

### Phase 4: Channel Occupancy Redesign

Status: Completed in the first loop.

1. Completed - Refine the channel-overlap view after first-loop validation.
2. Completed - Verify channel width, overlap, RSSI strength, hidden SSIDs, and
   connected APs.
3. Completed - Compare the result with the author's target UI.
4. Completed - Commit the channel visualization improvement.

### Phase 5: Interaction and Loop Closure

Status: Completed for this task. Selected-network cross-highlighting remains a
deferred enhancement, not a blocker for this first-loop task.

1. Completed - Add panel-local band controls or an equivalent clear interaction
   model.
2. Deferred - Add selected-network cross-highlighting if static readability is stable.
3. Completed - Re-run the target UI comparison.
4. Not needed - If the app still does not improve enough, create a follow-up TDL gap
   analysis and loop back through requirements, task planning, implementation,
   build, run, and comparison.
5. Completed - Mark this task completed only after tests, launch verification, and visual
   inspection show the app is both functional and meaningfully closer to the
   target UI.

## Acceptance Criteria

- Completed - FR-cf9il and NFR-ubj4m are linked from a task and ADR.
- Completed - Adversarial review has been completed and review outcomes are
  reflected in this task or rejected with rationale.
- Completed - `swift test` succeeds after implementation.
- Completed - `./script/build_and_run.sh --verify` succeeds after
  implementation.
- Completed - Browser inspection of the target UI and Computer Use inspection
  of BeaconTrace have been run in the final comparison cycle.
- Completed - Visual evidence uses fixture data for stored artifacts; real
  Wi-Fi inspection remains local-only and does not record raw identifiers.
- Completed - The first loop includes chart containment and minimal
  channel-overlap visualization, not only table polish.
- Completed - Remaining visual or functional gaps are either fixed or captured
  in a new TDL analysis document before stopping.

## Validation Log

- 2026-05-16 - Created and reviewed the TDL chain for AN-e3s2i, FR-cf9il,
  NFR-ubj4m, ADR-esxfh, and T-smuj7.
- 2026-05-16 - Added and tested presentation models for signal quality,
  strongest-network ordering, empty data, and channel occupancy.
- 2026-05-16 - Implemented bounded Swift Charts panels, band-specific channel
  occupancy, signal-quality table rows, connected AP emphasis, and fixture
  launch mode.
- 2026-05-16 - Verified
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test` with
  13 passing tests after the final table-sorting change.
- 2026-05-16 - Verified fixture app launch with
  `./script/build_and_run.sh --verify-fixture`, then used Computer Use to scan
  fixture data and inspect the running BeaconTrace window.
- 2026-05-16 - Re-inspected the author's target UI through browser automation
  at a nominal desktop viewport and compared it with BeaconTrace's fixture scan
  result.

## Final Comparison

| Area | Result |
| --- | --- |
| Chart containment | Passed. Signal and channel charts remain inside their own panels. |
| Signal readability | Passed. Strongest networks are ranked with exact RSSI and quality color. |
| Channel readability | Passed for first loop. Band-specific channel intervals show overlap and connected AP context. |
| Table scannability | Passed. Signal bars, percentages, security badges, and connected badge are readable. |
| Table sorting | Passed. RSSI header reorders rows in the running app. |
| Target UI parity | Meaningfully improved. BeaconTrace is still a native macOS interpretation, not a pixel copy. |
| Deferred work | Selected-network cross-highlighting and richer channel-shape rendering remain future enhancements. |

## External References

- N/A - Derived from local analysis AN-e3s2i.
