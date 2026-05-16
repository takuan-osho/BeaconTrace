# Build Native macOS Wi-Fi Analyzer Plan

## Metadata

- **ID**: T-4ynzy
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: N/A - Not yet assigned
- **Status**: In Progress
- **Date**: 2026-05-16

## Links

- **Analysis**: N/A - Initial specification is the project starting point
- **Requirements**: [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-4ynzy design](design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Phases

### Phase 1: Project Bootstrap

1. Add `Package.swift` for a macOS SwiftUI executable and Swift Testing target.
2. Add the source directory structure from the requirement and ADR.
3. Add `script/build_and_run.sh` as the canonical build, bundle, launch, and
   process verification entrypoint.
4. Add `.codex/environments/environment.toml` pointing the Codex Run action at
   the script.
5. Build the empty app shell and commit the bootstrap.

### Phase 2: Domain and Pure Logic

1. Add value models for networks, channels, security, snapshots, filters, and
   errors.
2. Add channel block calculation.
3. Add Information Element parsing and security classification.
4. Add fixture-driven Swift Testing coverage.
5. Run `swift test` and commit the pure logic.

### Phase 3: OS Services and Scheduling

1. Add `LocationPermissionService` with explicit user-triggered authorization.
2. Add `CoreWLANScanner` behind a `WiFiScanning` protocol.
3. Add `ScanScheduler` actor with single-flight manual and automatic scans.
4. Add fake services for deterministic scheduler/store tests.
5. Run `swift test` and commit service integration.

### Phase 4: SwiftUI Analyzer UI

1. Add `BeaconTraceApp`, `ScanStore`, and app-wide state ownership.
2. Add `NavigationSplitView`, toolbar scan actions, filters, summary metrics,
   charts, and table rendering.
3. Add CSV export with redacted default mode.
4. Run tests and build the app bundle.
5. Commit the usable analyzer UI.

### Phase 5: Verification and Traceability Closure

1. Run `script/build_and_run.sh --verify`.
2. Confirm a `BeaconTrace` process launches from `dist/BeaconTrace.app`.
3. Run `swift test`.
4. Update this task status and document any runtime limitations, such as a
   missing Location Services grant or unavailable Wi-Fi hardware.
5. Commit traceability closure.

## Acceptance Criteria

- `swift test` succeeds.
- `script/build_and_run.sh --verify` builds, bundles, launches, and verifies the
  app process.
- The app uses SwiftUI, CoreWLAN, CoreLocation, and Swift Charts without
  third-party runtime dependencies.
- Scan execution is single-flight and does not run on the main actor.
- The UI shows scan state, permission state, filters, summary metrics, charts,
  and a network table.
- Location permission is requested only from an explicit user action.
- SSID and BSSID are not logged by default.

## External References

- N/A - This plan is derived from the local requirement and ADR.
