# Build Native macOS Wi-Fi Analyzer Plan

## Metadata

- **ID**: T-4ynzy
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: N/A - Not yet assigned
- **Status**: Completed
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

1. Completed - Add `Package.swift` for a macOS SwiftUI executable and Swift Testing target.
2. Completed - Add the source directory structure from the requirement and ADR.
3. Completed - Add `script/build_and_run.sh` as the canonical build, bundle, launch, and
   process verification entrypoint.
4. Completed - Add `.codex/environments/environment.toml` pointing the Codex Run action at
   the script.
5. Completed - Build the empty app shell and commit the bootstrap.

### Phase 2: Domain and Pure Logic

1. Completed - Add value models for networks, channels, security, snapshots, filters, and
   errors.
2. Completed - Add channel block calculation.
3. Completed - Add Information Element parsing and security classification.
4. Completed - Add fixture-driven Swift Testing coverage.
5. Completed - Run `swift test` and commit the pure logic.

### Phase 3: OS Services and Scheduling

1. Completed - Add `LocationPermissionService` with explicit user-triggered authorization.
2. Completed - Add `CoreWLANScanner` behind a `WiFiScanning` protocol.
3. Completed - Add `ScanScheduler` actor with single-flight manual and automatic scans.
4. Completed - Add fake services for deterministic scheduler tests.
5. Completed - Run `swift test` and commit service integration.

### Phase 4: SwiftUI Analyzer UI

1. Completed - Add `BeaconTraceApp`, `ScanStore`, and app-wide state ownership.
2. Completed - Add `NavigationSplitView`, toolbar scan actions, filters, summary metrics,
   charts, and table rendering.
3. Completed - Add CSV export with redacted default mode.
4. Completed - Run tests and build the app bundle.
5. Completed - Commit the usable analyzer UI.

### Phase 5: Verification and Traceability Closure

1. Completed - Run `script/build_and_run.sh --verify`.
2. Completed - Confirm a `BeaconTrace` process launches from `dist/BeaconTrace.app`.
3. Completed - Run `swift test`.
4. Completed - Update this task status and document any runtime limitations, such as a
   missing Location Services grant or unavailable Wi-Fi hardware.
5. Completed - Commit traceability closure.

## Acceptance Criteria

- Completed - `swift test` succeeds.
- Completed - `script/build_and_run.sh --verify` builds, bundles, launches, and verifies the
  app process.
- Completed - The app uses SwiftUI, CoreWLAN, CoreLocation, and Swift Charts without
  third-party runtime dependencies.
- Completed - Scan execution is single-flight and CoreWLAN work is isolated behind the scanner boundary.
- Completed - The UI shows scan state, permission state, filters, summary metrics, charts,
  and a network table.
- Completed - Location permission is requested only from an explicit user action.
- Completed - SSID and BSSID are not logged by default.

## Verification

- `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test`
  passed with 9 Swift Testing tests.
- `./script/build_and_run.sh --verify` built the package, staged
  `dist/BeaconTrace.app`, launched it, and verified the `BeaconTrace` process.

## Runtime Notes

- Full Xcode is available at `/Applications/Xcode.app`, while global
  `xcode-select` points at Command Line Tools. The run script sets
  `DEVELOPER_DIR` to the full Xcode path when present.
- Real Wi-Fi scan results still depend on the user's Location Services grant,
  Wi-Fi hardware availability, and macOS CoreWLAN behavior on the machine where
  the app is launched.

## External References

- N/A - This plan is derived from the local requirement and ADR.
