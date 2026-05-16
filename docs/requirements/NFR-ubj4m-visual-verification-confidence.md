# Visual Verification Confidence

## Metadata

- **ID**: NFR-ubj4m
- **Type**: Non-Functional Requirement
- **Category**: Reliability
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: N/A - Not yet assigned
- **Status**: Accepted
- **Date**: 2026-05-16

## Links

- **Analysis**: [AN-e3s2i](../analysis/AN-e3s2i-target-ui-ux-gap-analysis.md)
- **Requirements**: [FR-cf9il](FR-cf9il-target-ui-analysis-surface.md)
- **Related ADRs**: [ADR-esxfh](../adr/ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-smuj7](../tasks/T-smuj7-improve-analysis-surface/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

AN-e3s2i identified a real visual failure: chart content could overlap adjacent
UI, making the analyzer difficult to interpret. A normal compile and unit test
pass is not enough to prove this class of problem is fixed.

BeaconTrace needs repeatable confidence that the analysis surface remains
readable after UI changes.

## Requirement

BeaconTrace must verify analysis-surface quality through a combination of
deterministic logic tests, build checks, and runtime visual inspection.

## Acceptance Criteria

1. Pure calculations used for signal quality, channel occupancy, ordering, and
   chart-ready data must have deterministic tests.
2. Each implementation cycle and each phase-closing commit must be preceded by
   `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test` when
   the local environment supports it.
3. Each implementation cycle must launch the app with
   `./script/build_and_run.sh --verify`.
4. A running BeaconTrace window must be inspected with Computer Use after major
   analysis-surface changes.
5. The target UI must be re-inspected through browser automation during each
   comparison loop, so BeaconTrace is judged against the same reference behavior
   rather than memory.
6. If visual inspection shows no meaningful improvement, a new or updated TDL
   analysis document must capture the remaining gap before the next loop starts.
7. Validation notes must record whether real Wi-Fi data or fixture data was
   used, because Location Services and hardware state can change runtime output.

## Visual Evidence Contract

Each comparison loop must produce local validation notes with:

1. Target UI reference capture metadata: browser viewport, interaction path,
   capture time, and screenshot path when a screenshot is stored locally.
2. BeaconTrace before/after capture metadata: app build commit, window size,
   data source, and capture path when a screenshot is stored locally.
3. A pass/fail table mapped to FR-cf9il acceptance criteria.
4. Fixed validation sizes:
   - Minimum: 1100 x 720
   - Nominal: 1440 x 950
   - Wide: 1728 x 1050
5. Fixture scenarios:
   - empty scan
   - 8 mixed networks
   - 30+ dense networks
   - duplicate SSIDs
   - hidden SSIDs
   - missing BSSID or width
   - connected AP on crowded 2.4 GHz
   - mixed 5 GHz and 6 GHz networks
   - scanning, stale, and failed states

Meaningful improvement requires zero P0 containment failures and visible
improvement in channel overlap, connected AP emphasis, and table scannability.

## Privacy Rules for Visual Evidence

Visual artifacts committed, attached to PRs, or stored in TDL documents must
use fixture data. Real Wi-Fi inspection is local-only. Notes may record pass or
fail, counts, and broad observations, but must not include raw SSID/BSSID,
screenshots, or screen recordings unless identifiers are redacted.

## Quality Bar

The app is not considered satisfactory until:

1. Charts no longer overlap or obscure adjacent text at the observed window
   size.
2. A human can identify the connected AP, strongest signals, and congested
   channel areas without reading every table cell.
3. Search, filtering, scanning, and export still work after the UI changes.
4. The app builds, tests, launches, and renders real scan data when permissions
   and hardware allow it.

## External References

- N/A - Derived from local analysis AN-e3s2i.
