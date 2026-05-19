# Auto Scan Interval Live Update Plan

## Metadata

- **ID**: T-autoscan-interval-live-update
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Swift concurrency reviewer, SwiftUI reviewer, QA reviewer
- **Status**: In Progress
- **Date**: 2026-05-19

## Links

- **Requirements**: [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Design**: [design.md](design.md)
- **Issue**: N/A - Follow-up from external review
- **PR**: N/A - Local follow-up branch

## Phases

### Phase 1: TDL Setup and Documentation Review

Status: Completed.

1. Completed - Create this TDL task design and plan.
2. Completed - Run Swift concurrency, SwiftUI, and QA adversarial review of the
   documentation.
3. Completed - Fix accepted documentation findings and repeat review until no
   actionable findings remain.

### Phase 2: Implementation

Status: Completed.

1. Completed - Add a `ScanStore` interval setter that persists through
   `SettingsStore`.
2. Completed - Track the Auto Scan loop phase and reschedule only the sleeping
   phase when the effective clamped interval changes.
3. Completed - Route toolbar and settings interval controls through the
   `ScanStore` setter.
4. Completed - Add focused `ScanStore` tests.

### Phase 3: Validation and Review Loop

Status: Completed.

1. Completed - Run SwiftPM tests with the Xcode toolchain.
2. Completed - Run adversarial implementation review.
3. Completed - Fix accepted findings and repeat review until no actionable
   findings remain.

### Phase 4: Commit and Push

Status: In Progress.

1. Pending - Stage the coherent Auto Scan interval slice.
2. Pending - Generate a `gcm`-style commit message from staged changes.
3. Pending - Commit and push the branch.

## Acceptance Criteria

- Updating the interval persists through `SettingsStore`.
- Updating the interval while Auto Scan is disabled does not start Auto Scan.
- Updating the interval while Auto Scan is enabled and sleeping reschedules the
  next scan from the new interval without allowing the old sleep to run to
  completion.
- Updating the interval while Auto Scan is actively scanning does not cancel or
  suppress the in-flight scan.
- Updating the interval while Auto Scan is enabled but location is not
  authorized does not request permission and does not start scanning.
- Updating the interval to the same effective clamped value does not restart the
  auto-scan task unnecessarily.
- Toolbar and Settings controls use the same interval update path.
- Existing Auto Scan startup, permission, and cancellation behavior remains
  unchanged.
- Full SwiftPM tests pass with the Xcode toolchain.
- Reviewers find no remaining actionable blocker or high-value correction for
  this slice.

## Validation Log

- 2026-05-19 - Created follow-up TDL task after confirming the Settings window
  can change the interval while Auto Scan is active, while the current auto-scan
  loop only reads the interval before entering `Task.sleep`.
- 2026-05-19 - Documentation review found the initial restart design would
  cancel in-flight scans, start loops from permission-required states, and turn
  interval changes into immediate scans. Updated the design to track loop phase,
  reschedule only while sleeping, leave active scans running, and add tests for
  unauthorized states, same effective values, and non-fragile sleep reschedule
  proof.
- 2026-05-19 - Implemented `ScanStore.setAutoScanIntervalSeconds(_:)`, internal
  auto-scan loop phase/generation tracking, sleep-only rescheduling, and shared
  toolbar/settings setter bindings. Added `ScanStore` tests for disabled
  updates, sleeping-loop reschedule, in-flight scan preservation, unauthorized
  states, and same effective clamped values. Xcode toolchain `swift test`
  passed with 91 Swift Testing tests.
- 2026-05-19 - Implementation review found the sleeping-reschedule test did not
  prove the replacement sleep could actually wake into the next scan, and the
  unauthorized case only covered `.notDetermined`. Added an injectable
  `AutoScanSleeping` seam with a manual test sleeper, verified the replacement
  sleep wakes into a second scan, and parameterized unauthorized interval tests
  over `.notDetermined`, `.denied`, `.restricted`, and `.unknown`. Xcode
  toolchain `swift test` passed with 91 Swift Testing tests.
- 2026-05-19 - Final implementation review across Swift concurrency, SwiftUI,
  and QA found no actionable issues. Reviewers confirmed sleep-only reschedule,
  in-flight scan preservation, unauthorized-state no-op behavior, shared UI
  setter wiring, and deterministic ScanStore interval tests.

## External References

- N/A - Derived from current repository implementation.
