# Build Native macOS Wi-Fi Analyzer

## Metadata

- **ID**: T-4ynzy
- **Type**: Task Design
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: N/A - Not yet assigned
- **Status**: Completed
- **Date**: 2026-05-16

## Links

- **Analysis**: N/A - Initial specification is the project starting point
- **Requirements**: [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-4ynzy plan](plan.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Objective

Create a native macOS Wi-Fi analyzer that can be built and launched from this
repository, scans nearby Wi-Fi networks through CoreWLAN when Location Services
permits it, and renders the result in a SwiftUI table and charts-oriented
analysis surface.

## Build Shape

The current local environment has Swift 6.3 available through Command Line
Tools, while `xcodebuild` requires a full Xcode developer directory that is not
selected. To keep the project buildable here without adding third-party tools,
BeaconTrace starts as a Swift Package executable that stages a project-local
`.app` bundle for launch.

The package layout is:

```text
Package.swift
Sources/BeaconTrace/
  App/
  Views/
  Models/
  Stores/
  Services/
  Parsing/
  Channel/
  Support/
Tests/BeaconTraceTests/
script/build_and_run.sh
.codex/environments/environment.toml
```

`script/build_and_run.sh` is the canonical local entrypoint. It builds the
SwiftPM executable, creates `dist/BeaconTrace.app`, writes bundle metadata and
Location Services usage strings, stops an existing BeaconTrace process, and
launches the fresh bundle. This gives the app a bundle identifier and
Info.plist path for macOS privacy prompts even before a full Xcode project is
introduced.

## Core Design

`ScanStore` is the `@MainActor @Observable` app state owner. It exposes scan
state, filtered results, summary metrics, selected filter state, and scan
actions to SwiftUI. It delegates scanning to a `ScanScheduler` actor so manual
and automatic scans stay single-flight.

`CoreWLANScanner` is the only normal application service that touches
CoreWLAN. It converts `CWNetwork` and `CWInterface` values into `Sendable`
domain models before returning to the store. If Location Services is not
authorized or CoreWLAN cannot scan, it surfaces typed `ScanError` values.

`LocationPermissionService` is `@MainActor` and owns `CLLocationManager`. It
requests permission only from a user action and reports value authorization
state to `ScanStore`.

`InformationElementParser` handles beacon Information Element parsing. The
initial implementation includes enough parsing to distinguish WPA, RSN,
WPA2/WPA3 transition, open, malformed, and unknown evidence, while keeping
CoreWLAN predicate results as diagnostics.

`ChannelBlockCalculator` models 2.4 GHz, 5 GHz, and 6 GHz channel blocks. It is
pure logic and covered by Swift Testing fixtures.

## UI Design

The main scene uses `WindowGroup` and `NavigationSplitView`.

- Sidebar: band filter, security filter, scan status, permission status
- Toolbar: manual scan, auto-scan toggle, export action
- Main content: summary metrics, channel occupancy chart, RSSI chart, network
  table, and detail area for selected network state

SwiftUI views render state and call store intents. They do not call CoreWLAN,
CoreLocation, parsers, or scheduler actors directly.

## Test Design

Deterministic tests use Swift Testing and avoid real Wi-Fi hardware.

- Channel block calculation fixtures
- Security classification fixtures
- Information Element parser fixtures
- Scan scheduler single-flight behavior using fake scanner services
- Store filtering and sorting with fixture snapshots

Hardware behavior is verified through manual smoke checks after the app
launches: permission prompt, scan success, denied permission recovery, and
connected AP highlighting.

## Implementation Result

BeaconTrace now builds as a SwiftPM-backed SwiftUI macOS app and launches from
`dist/BeaconTrace.app`. The app includes:

- `@MainActor @Observable` `ScanStore` state ownership
- CoreWLAN scanning behind `CoreWLANScanner`
- CoreLocation authorization behind `LocationPermissionService`
- single-flight scan execution through `ScanScheduler`
- beacon Information Element parsing and CoreWLAN security diagnostics
- band and security filtering
- summary metrics, RSSI chart, channel occupancy chart, and network table
- redacted CSV export through a user-selected save panel

The local environment has full Xcode installed at
`/Applications/Xcode.app/Contents/Developer`, but `xcode-select` points at
Command Line Tools. The run script sets `DEVELOPER_DIR` to the full Xcode path
when present so local builds use the matching SDK and compiler.

## Commit Traceability

Implementation commits for this task should reference:

- `Implements: FR-5nsmh`
- `Related ADR: ADR-ifyc8`
- `Task: T-4ynzy`

## External References

- N/A - This design is derived from the local requirement and ADR.
