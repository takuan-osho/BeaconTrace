# Native macOS Wi-Fi Analyzer Architecture

## Metadata

- **ID**: FR-5nsmh
- **Type**: Functional Requirement
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: N/A - Not yet assigned
- **Status**: Accepted
- **Date**: 2026-05-13

## Links

- **Analysis**: N/A - This initial specification is the project starting point
- **Requirements**: [FR-m6v9d](FR-m6v9d-xcode-app-shell-swiftpm-modules.md) refines the app-project packaging direction with an Xcode app shell plus SwiftPM modules
- **Related ADRs**: [ADR-ifyc8](../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-4ynzy](../tasks/T-4ynzy-build-native-macos-wifi-analyzer/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Audience

Developers implementing BeaconTrace as a Swift macOS app, including developers
who are not yet familiar with Swift, macOS, or CoreWLAN.

## TL;DR

BeaconTrace is designed as a **native macOS app built with SwiftUI, CoreWLAN, CoreLocation, and Swift Charts**.

The preferred architecture is:

| Area | Decision |
| --- | --- |
| UI | SwiftUI `WindowGroup` + `NavigationSplitView` + `Table` + `Charts` |
| Wi-Fi scan | CoreWLAN `CWWiFiClient` / `CWInterface.scanForNetworks(...)` |
| Location permission | The app owns CoreLocation `CLLocationManager` directly |
| Security display | Parse `CWNetwork.informationElementData` and use beacon / RSN / WPA IE evidence as the primary display |
| CoreWLAN display | Keep `supportsSecurity(...)` results as diagnostic columns |
| Real-time updates | `ScanScheduler` runs single-flight scans at a 3-10 second interval |
| Charts | Start with Swift Charts; use SwiftUI `Canvas` only if channel-shape rendering requires it |
| Dependencies | No third-party runtime dependency in the initial version |
| Initial delivery | It is enough for the initial phase that the app can be built and run from this repository on macOS 14+; the scaffold must include a documented local run path |
| Future distribution | Do not block future Developer ID signing, Hardened Runtime, or notarization |
| Supply-chain posture | Add no app-runtime dependency in the initial version; start with zero SwiftPM dependencies by default |

## Context

BeaconTrace needs to handle macOS privacy permissions, Wi-Fi hardware APIs,
periodic scanning, chart rendering, and future signed distribution as one
coherent native app. The initial design separates OS permissions, scanning,
parsing, UI, history, and export behind clear internal responsibility
boundaries.

The main constraints are:

| Constraint | BeaconTrace handling |
| --- | --- |
| Location Services | The app bundle owns the `Info.plist` usage strings and entitlement, and requests permission directly from a user action |
| Error propagation | Permission, scan, and parser states are exposed to the UI as typed state |
| Security display | `informationElementData` is parsed; CoreWLAN predicates are separated as diagnostics |
| Supply chain | The initial version uses Apple frameworks and has no third-party runtime dependency |
| Channel modeling | 2.4GHz / 5GHz / 6GHz and 20/40/80/160 MHz widths are modeled as domain data, not as a purely symmetric display shape |

## Design Goals

### Must

1. Integrate correctly with macOS Location Services.
2. Scan nearby Wi-Fi networks through CoreWLAN.
3. Display 2.4GHz, 5GHz, and 6GHz networks.
4. Show RSSI, BSSID, channel, bandwidth, and security.
5. Distinguish beacon / Information Element-derived security from CoreWLAN predicate diagnostics.
6. Provide manual scan and auto scan at a 3-10 second interval.
7. Minimize supply-chain risk from dependencies.

### Should

1. Highlight the currently connected AP.
2. Filter by SSID, BSSID, band, and security.
3. Show short-term RSSI history.
4. Provide CSV export.
5. Provide a path to macOS System Settings.

### Non-Goals

| Non-goal | Reason |
| --- | --- |
| Changing the active Wi-Fi network | BeaconTrace is an analysis tool, not a connection manager |
| Reading passwords or Keychain Wi-Fi secrets | These permissions are unnecessary |
| Embedding an in-app local server | It complicates the supply chain and permission model |
| Menu-bar-only app | Charts, tables, and diagnostic detail require a normal window |

## Recommended Architecture

```mermaid
flowchart TD
  App["BeaconTraceApp"]
  UI["SwiftUI Views"]
  Store["ScanStore (@Observable, MainActor)"]
  Scheduler["ScanScheduler actor"]
  Scanner["CoreWLANScanner"]
  Location["LocationPermissionService @MainActor"]
  Parser["InformationElementParser"]
  Channel["ChannelPlan"]
  History["ScanHistoryStore"]
  Export["ExportService"]
  Logging["OSLog"]

  App --> UI
  UI --> Store
  Store --> Location
  Store --> Scheduler
  Scheduler --> Scanner
  Scanner --> Parser
  Scanner --> Channel
  Store --> History
  UI --> Export
  Store --> Logging
```

### Layer Responsibilities

| Layer | Example types | Responsibility |
| --- | --- | --- |
| App | `BeaconTraceApp` | Scene declaration, commands, settings |
| Views | `ContentView`, `NetworkTableView`, `ChannelChartView` | Rendering and user actions |
| Store | `ScanStore` | App-wide scan session, scan results, scan state, bounded history, permission state |
| Window state | `FilterState`, `NetworkListState` | Per-window selection, filters, sort order, and column visibility |
| Services | `CoreWLANScanner`, `LocationPermissionService` | OS API integration |
| Domain | `WiFiNetwork`, `SecurityInfo`, `ChannelInfo` | Pure value models |
| Parser | `InformationElementParser` | Beacon / RSN / WPA IE parsing |
| Export | `CSVExportService`, `ImageExportService` | File output |

## Module Layout

Use this repository shape around a macOS Xcode app target. Local Swift package
modules may be introduced later for pure logic, but the app bundle,
`Info.plist`, entitlements, and launch target must stay explicit.

```text
BeaconTrace/
  App/
    BeaconTraceApp.swift
    AppCommands.swift
  Views/
    ContentView.swift
    SidebarView.swift
    NetworkTableView.swift
    ChannelChartView.swift
    SignalHistoryChartView.swift
    ScanStatusView.swift
    PermissionRequiredView.swift
    SettingsView.swift
  Models/
    WiFiNetwork.swift
    NetworkObservationID.swift
    BSSID.swift
    SecurityInfo.swift
    ChannelInfo.swift
    ScanSnapshot.swift
    ScanError.swift
    FilterState.swift
    NetworkListState.swift
  Stores/
    ScanStore.swift
    ScanHistoryStore.swift
    SettingsStore.swift
  Services/
    CoreWLANScanner.swift
    LocationPermissionService.swift
    ExportService.swift
  Parsing/
    InformationElementParser.swift
    RSNParser.swift
    WPAParser.swift
  Channel/
    ChannelPlan.swift
    ChannelBlockCalculator.swift
  Support/
    Formatters.swift
    SystemSettingsURL.swift
    Logger.swift
BeaconTraceTests/
  InformationElementParserTests.swift
  ChannelBlockCalculatorTests.swift
  SecurityClassificationTests.swift
  ScanSchedulerTests.swift
script/
  build_and_run.sh
.codex/
  environments/
    environment.toml
```

## Component Design

### 1. LocationPermissionService

`LocationPermissionService` manages CoreLocation authorization state on
`@MainActor`. It retains `CLLocationManager`, owns delegate callbacks, and
publishes authorization state for the UI.

| State | UI | Behavior |
| --- | --- | --- |
| `notDetermined` | Permission-required view | Request permission from a user action with `requestWhenInUseAuthorization()` |
| `authorizedAlways` / `authorizedWhenInUse` | Normal app UI | Scanning is allowed |
| `denied` / `restricted` | Settings guidance | Show a button to open System Settings |

Design notes:

- Call `requestWhenInUseAuthorization()` only while the app is foreground.
- Debug and Release app bundles must include both `NSLocationUsageDescription` and `NSLocationWhenInUseUsageDescription`.
- `CoreWLANScanner` must not initiate location authorization. It either requires an already-authorized state or returns `ScanError.permissionRequired`.
- A sandboxed release configuration must enable `com.apple.security.app-sandbox` and `com.apple.security.personal-information.location`.
- Do not show a permission prompt immediately on launch. Request permission from the first scan action or an onboarding panel.

### 2. CoreWLANScanner

`CoreWLANScanner` hides CoreWLAN details behind a service boundary.

Main flow:

1. Get the interface with `CWWiFiClient.shared().interface()`.
2. Run `scanForNetworks(withName: nil)`.
3. Convert each `CWNetwork` into a `WiFiNetwork` domain model.
4. Pass `informationElementData` to `InformationElementParser`.
5. Get the connected BSSID, if available, from `CWInterface.bssid()`.

Important constraints:

- Scans must not overlap. `ScanScheduler` enforces single-flight execution.
- Never pass `CWNetwork` directly to UI. Convert it to value models.
- Convert `CWNetwork` / `CWInterface` data into `Sendable` domain models inside the scanner boundary before crossing actor boundaries.
- Treat CoreWLAN results as optional where appropriate because OS version, hardware state, and permission state can affect availability.

### 3. InformationElementParser

The parser is the source of truth for the displayed security label.

| Input | Output |
| --- | --- |
| `CWNetwork.informationElementData` | `SecurityInfo` |

Example model:

```swift
struct SecurityInfo: Equatable, Sendable {
    var displayName: String
    var hasWPAInformationElement: Bool
    var hasRSNInformationElement: Bool
    var akmSuites: [AKMSuite]
    var pairwiseCiphers: [CipherSuite]
    var coreWLANDiagnostics: CoreWLANSecurityDiagnostics
}
```

Classification rules:

| Beacon evidence | Display |
| --- | --- |
| WPA IE + RSN IE | `WPA/WPA2-Personal` |
| RSN IE + AKM `SAE` + `PSK` | `WPA2/WPA3-Personal` |
| RSN IE + AKM `SAE` | `WPA3-Personal` |
| RSN IE + AKM `PSK` | `WPA2-Personal` |
| WPA IE only | `WPA-Personal` |
| no WPA / RSN IE and no other privacy or legacy security evidence | `Open` |
| no WPA / RSN IE but legacy privacy or incomplete evidence exists | `Legacy/Unknown` |
| malformed or unknown IE | `Unknown` |

Keep CoreWLAN `supportsSecurity(...)` results in a separate diagnostic field.
They are Apple API diagnostics and are not the primary source for the UI
security label.

### 4. ScanScheduler

`ScanScheduler` is an actor responsible for scan cadence.

Responsibilities:

- Single-flight: never start a scan while a previous scan is still running.
- Manual scans do not run concurrently. If a manual scan is requested during an active scan, coalesce it into at most one pending scan.
- Auto-scan cadence is completion-based: after a scan finishes, wait the configured interval before starting the next scan.
- Use exactly one app-wide scheduler per process. Do not create one CoreWLAN scan loop per window.
- Extend the interval or pause scanning while the app is backgrounded or no main window is visible.
- Record scan duration and result count as metrics.

Recommended intervals:

| Mode | Interval |
| --- | --- |
| Manual | Immediate |
| Active auto scan | Default 5 seconds, configurable within 3-10 seconds |
| Background | 30 seconds or longer, or paused |
| Permission missing | Paused |

### 5. ScanStore

`ScanStore` is the center of UI state.

App-wide state it owns:

- latest snapshot
- scan state: idle / scanning / permissionRequired / failed
- bounded in-memory scan history
- permission state
- scheduler control
- durable settings access

Window-scoped state:

- selected network
- filters
- sort order
- visible columns

Keep window state in SwiftUI-owned `@State` values and use `@SceneStorage`
only for lightweight, nonsensitive restoration such as selected band, sort
descriptor, sidebar selection, or column visibility. Do not store SSID/BSSID
search text, selected BSSID, scan snapshots, or history in `@SceneStorage`.
Use `SettingsStore` or `@AppStorage` for durable user preferences such as
auto-scan interval and export defaults.

Target macOS 14+ and use `@Observable` + `@MainActor`. macOS 13 and older are
out of scope for the initial version; supporting them later requires a separate
ADR.

## UI Design

### Scene Structure

| Scene | Use | Reason |
| --- | --- | --- |
| `WindowGroup` | Yes | Show a normal macOS main window |
| `Settings` | Yes | Store scan interval, export defaults, and privacy defaults |
| `MenuBarExtra` | Not initially | The main analysis surface is charts and tables |

### SwiftUI State and Actions

- `BeaconTraceApp` creates one app-wide `ScanStore` for the process and passes
  it explicitly into the main scene.
- The app exposes scan, auto-scan, export, search focus, and settings actions
  through toolbar items and `Commands` with keyboard shortcuts where useful.
- SwiftUI views render value snapshots and send user intents to the store. They
  must not call CoreWLAN, request Location Services, parse Information Elements,
  or start asynchronous per-row work from `body`, table cells, or chart marks.
- Use native macOS source-list/sidebar behavior, semantic colors, and
  system-adaptive materials. Avoid fixed light backgrounds or opaque custom
  root-pane fills unless a later design decision explicitly requires them.

### Screen Structure

Use `NavigationSplitView`: filters, band selection, and status on the left;
charts and table on the right.

```text
+-------------------------------------------------------------+
| Toolbar: Scan | Auto Scan | Export | Search                 |
+----------------------+--------------------------------------+
| Sidebar              | Summary metrics                        |
| - All / 2.4 / 5 / 6  | Signal chart                          |
| - Security filters   | Channel occupancy chart                |
| - Scan status        | Network table                          |
+----------------------+--------------------------------------+
```

### Table Columns

| Column | Content |
| --- | --- |
| SSID | `(hidden)` for hidden SSIDs |
| BSSID | AP identifier, or `(unavailable)` if CoreWLAN omits it |
| Connected | Connected badge |
| RSSI | dBm |
| Signal | 0-100% |
| Band | 2.4 / 5 / 6 GHz |
| Channel | Primary channel |
| Width | 20 / 40 / 80 / 160 MHz |
| Security | Beacon-derived security |
| CoreWLAN | `supportsSecurity(...)` diagnostics |

### Charts

| Chart | Recommended implementation | Notes |
| --- | --- | --- |
| RSSI bar chart | Swift Charts `BarMark` | Enough for initial signal-strength display |
| Channel occupancy | Start with Swift Charts `LineMark` / `AreaMark` | Use `Canvas` if Wi-Fi-style trapezoid or curve shapes are needed |
| RSSI history | Swift Charts `LineMark` | Keep scan history in a ring buffer |

Channel occupancy depends on accurate width calculation. Define
`ChannelBlockCalculator` as a domain service and test 2.4GHz / 5GHz / 6GHz
with 20/40/80/160 MHz channel block fixtures.

## API / Framework Selection

### Adopted

| API / framework | Purpose | Reason |
| --- | --- | --- |
| SwiftUI | UI | Native macOS `WindowGroup`, `Settings`, `Table`, and toolbar support |
| CoreWLAN | Wi-Fi scan | Apple's Wi-Fi framework |
| CoreLocation | Location Services permission | Required permission model for Wi-Fi scanning |
| Charts | RSSI / channel / history chart | Apple framework, no dependency |
| AppKit interop | Open System Settings, alert support | Limited to macOS operations SwiftUI does not cover well |
| OSLog | Logging | Works with Console.app and unified logging |
| Swift Testing | Unit / integration tests | Deterministic parser, channel, classifier, scheduler tests |

### Not Adopted Initially

| Technology | Reason |
| --- | --- |
| Browser-shell desktop app | Heavy and increases package supply-chain surface |
| Scripting-language packaged app | Makes Location Services, signing, and distribution more complex |
| Local HTTP server runtime | Unnecessary in a native app and may require network entitlements |
| Web frontend / third-party chart runtime | Native SwiftUI + Charts is enough initially |
| Third-party SwiftPM chart library | Start with Apple Charts / Canvas first |

## Permissions, Signing, and Distribution

Initial delivery means the app can be built and run from this repository on
macOS 14 or newer. Public distribution is not required now.

However, early implementation must not block future Developer ID signing,
Hardened Runtime, notarization, or normal-user distribution. Keep Info.plist
keys, entitlements, OS API boundaries, and dependency policy compatible with a
future signed distribution.

### Info.plist

The Debug and Release built app bundles must include:

```xml
<key>NSLocationUsageDescription</key>
<string>BeaconTrace uses Location Services only to let macOS return nearby Wi-Fi network names and access point identifiers. Scan results stay on this Mac unless you export them.</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>BeaconTrace uses Location Services only to let macOS return nearby Wi-Fi network names and access point identifiers. Scan results stay on this Mac unless you export them.</string>
```

`LocationPermissionService` calls `requestWhenInUseAuthorization()` assuming
these keys exist in the built app bundle.

### Entitlements

For future sandboxed distribution profiles:

```xml
<key>com.apple.security.app-sandbox</key>
<true/>
<key>com.apple.security.personal-information.location</key>
<true/>
```

For export to a user-selected path:

```xml
<key>com.apple.security.files.user-selected.read-write</key>
<true/>
```

Because BeaconTrace does not run an in-app local server,
`com.apple.security.network.server` is normally unnecessary.

### Signing and Notarization

A notarized public artifact is not required in the initial phase. If public
distribution is added later, the distributed build must use:

1. Developer ID Application signing
2. Hardened Runtime
3. Notarization
4. Stapling
5. `spctl -a -vv` verification

Do not document `xattr -d com.apple.quarantine` as a normal user installation
path.

## Supply-Chain Defense

Package lifecycle scripts, build-time code execution, CI secrets, and developer
tokens are major supply-chain attack surfaces.

BeaconTrace reduces attack surface by reducing dependencies first.

### Runtime Dependency Policy

| Policy | Details |
| --- | --- |
| Initial version | No third-party runtime dependency |
| SwiftPM source package | Adopt only when needed; require a prior ADR and exact revision pinning |
| SwiftPM binary target | Prohibited by default; if needed, require a separate ADR, signature, notarization, and checksum verification |
| Swift macro / build plugin | Prohibited by default; requires a separate ADR because it is build-time code execution |
| Non-Swift package manager | Not used by the app runtime |
| Scripting-language package runtime | Not used by the app runtime |

### Build / CI Policy

| Item | Policy |
| --- | --- |
| CI token | Read-only by default; future release jobs must be separated |
| Secrets | Do not expose secrets to pull requests from forks |
| Dependency update | No auto-merge; human review required |
| Lockfile | Commit `Package.resolved` when SwiftPM dependencies are introduced |
| Package scripts | Do not use them in the app runtime; disable script execution by default for unrelated docs tooling |
| Provenance | Publish checksum / signature for future public artifacts |
| Commit | Prefer signed tags for future release tags |

### Development Environment Policy

1. Building and running the app must not require an external package-manager install beyond the Apple toolchain.
2. If unrelated docs tooling uses external tools, keep it separate from the app root.
3. Do not place unnecessary secrets on CI runners. Future notarization credentials must be limited to a protected release job.
4. CI/CD release jobs must use least privilege.
5. Any dependency addition must be justified in an ADR explaining why Apple frameworks are insufficient.

## Data Model

```swift
struct WiFiNetwork: Identifiable, Equatable, Sendable {
    var id: NetworkObservationID
    var ssid: String?
    var bssid: BSSID?
    var rssi: Int
    var channel: ChannelInfo
    var security: SecurityInfo
    var isConnected: Bool
    var observedAt: Date
}

struct ChannelInfo: Equatable, Sendable {
    var primary: Int
    var band: WiFiBand
    var widthMHz: Int?
    var block: ClosedRange<Double>?
}

struct SecurityInfo: Equatable, Sendable {
    var displayName: String
    var hasWPAInformationElement: Bool
    var hasRSNInformationElement: Bool
    var akmSuites: [AKMSuite]
    var pairwiseCiphers: [CipherSuite]
    var coreWLANDiagnostics: CoreWLANSecurityDiagnostics
}
```

`BSSID` is a small validated value type, not an arbitrary `String`.
`CWNetwork.bssid` is optional, so do not coerce a missing BSSID into an invalid
sentinel. `NetworkObservationID` should prefer BSSID when it exists and use an
explicit ephemeral fallback when it does not. Hidden SSIDs are rendered as
`(hidden)` only at the view boundary, and missing BSSIDs are rendered as
`(unavailable)` only at the view boundary.

## Error Design

| Error | UI | Recovery |
| --- | --- | --- |
| Location not determined | Permission view | "Allow" button |
| Location denied | Settings view | Open System Settings |
| Interface unavailable | Warning | Ask the user to check Wi-Fi on/off |
| Scan failed | Inline error | Retry |
| Parser unknown IE | Debug only | Continue as unknown |

Do not block the app with alerts for normal recoverable errors. Show status in
a top status banner and optional detail inspector.

## Test Strategy

### Swift Testing Unit / Integration Tests

Use Swift Testing for deterministic unit and integration tests. Test targets
import `Testing` and use `@Test`, `#expect`, `#require`, `confirmation`, and
traits instead of `XCTestCase` / `XCTAssert*`.

Swift Testing runs tests in parallel by default, so inject fixtures and fake
services. Do not depend on shared mutable state or real Wi-Fi state.

| Target | Coverage |
| --- | --- |
| `InformationElementParser` | WPA / RSN / WPA3 transition / OWE / malformed IE |
| `ChannelBlockCalculator` | 2.4 / 5 / 6 GHz and 20/40/80/160 MHz |
| `SecurityClassifier` | Separation of beacon-derived security and CoreWLAN diagnostics |
| `ScanScheduler` | Single-flight, manual priority, pause/resume |
| `ScanStore` | Filtering / sorting / permission state / fixture snapshot publish |
| `ExportService` | Explicit redacted CSV and raw CSV modes |

Swift Testing notes:

- Prefer `struct` suites; do not inherit from `XCTestCase`.
- Use `init()` or test-local fixtures instead of `setUp` / `tearDown`.
- Use `async` tests and `confirmation` for asynchronous behavior.
- Mark view/store tests `@MainActor @Test` only when they require main actor isolation.
- Write fixture-based performance checks as Swift Testing tests and exclude CoreWLAN scan time from measurements.

### Integration Tests

Hardware-dependent tests are not required in CI.

| Test | Method |
| --- | --- |
| Location Services prompt | Manual smoke test |
| CoreWLAN scan | Real-Mac smoke test |
| Signed app launch | Future public distribution work with `codesign`, `spctl`, notarization check |

### Snapshot / UI Rendering Checks

Use SwiftUI previews and fixture-driven rendering tests for:

- permission required state
- scan success state
- mixed security AP
- connected AP highlight
- empty result
- scan failure

Do not add an XCTest target in the initial version. If future UI automation is
needed, record that as a follow-up decision because Swift Testing does not
provide UI automation APIs. Unit, integration, store, parser, scheduler,
export, and fixture-based performance tests remain Swift Testing targets.

## Phased Implementation Plan

### Phase 1: Native Scanner Core

1. Create the Xcode macOS app target and folder structure.
2. Add `script/build_and_run.sh` and `.codex/environments/environment.toml` so the repository has a documented local run path.
3. Implement `CoreWLANScanner` and `LocationPermissionService`.
4. Implement `InformationElementParser`.
5. Add parser unit tests with Swift Testing.

### Phase 2: Minimal SwiftUI App

1. Add `WindowGroup` + `ContentView`.
2. Display permission state and manual scan.
3. Render scan results in `NetworkTableView`.
4. Highlight the connected AP.

### Phase 3: Visualization

1. Implement RSSI bar chart with Swift Charts.
2. Implement channel occupancy chart with Swift Charts.
3. Switch only the channel chart to `Canvas` if Swift Charts cannot express the required shape.

### Phase 4: Product Hardening

1. Add a Settings scene.
2. Persist auto scan interval and nonsensitive column visibility using the appropriate app or scene storage. Keep sensitive SSID/BSSID filter text memory-only unless a future privacy decision permits persistence.
3. Add CSV / image export.
4. Confirm that entitlements and bundle design do not block future signing / notarization.

### Phase 5: Supply-Chain Hardening

1. Confirm local builds work with no third-party dependency.
2. Document that future release-job secrets are limited to a protected release job.
3. Preserve the future-public-artifact policy: signed tag, checksum, and notarization log.

## Decisions and Deferred Questions

### Resolved

| Topic | Decision | Reason |
| --- | --- | --- |
| Minimum macOS version | macOS 14+ | Allows straightforward use of SwiftUI, Charts, and Observation; macOS 13 and older are out of scope initially |
| Public distribution | Deferred initially | Prioritize build-and-run from this repository first |
| Future distribution | Do not block Developer ID signing, Hardened Runtime, or notarization | Avoid a later rewrite when public distribution begins |
| Menu bar extra | Defer | The main analysis UI is the table and charts; a menu bar item is status-only at most |
| Swift Charts vs Canvas | Prefer Swift Charts | No dependency; use Canvas only if chart precision is insufficient |
| CoreWLAN security display | Keep as diagnostics | Makes differences between Apple API predicates and beacon parsing explainable |

### Deferred

| Topic | Status | Reason |
| --- | --- | --- |
| App Sandbox and CoreWLAN scan | Deferred | Do not decide until a signed release artifact is tested on real hardware |
| Enterprise / OWE / vendor-specific security modes | Deferred | Decide v1 display classifications after fixtures and runtime evidence exist |
| Scan history persistence | Deferred | Initial version is memory-only; decide launch-to-launch persistence post-v1 |

## Additional Design Constraints

### macOS / Swift App Architecture

- `LocationPermissionService` owns `CLLocationManager` on `@MainActor`.
- `CoreWLANScanner` runs on a serial scanner actor / task outside MainActor.
- `scanForNetworks(withName:)` is blocking and must not run on the UI thread.
- With `WindowGroup`, the scan session is app-wide state. Per-window UI state stays in `@State`; use `@SceneStorage` only for lightweight nonsensitive restoration. Do not persist SSID/BSSID search text, selected BSSID, scan snapshots, or history through scene storage.
- Do not mix Developer ID, sandbox, Hardened Runtime, and App Store entitlement assumptions. Treat them by distribution profile.

### Wi-Fi Protocol and Security

- Do not infer 6GHz from channel number alone. Treat CoreWLAN band information as the source of truth.
- Classify security from AKM suites, not only from the presence of WPA / RSN IEs.
- Do not label `no WPA / RSN IE` as `Open` by itself. Legacy privacy or incomplete evidence is `Legacy/Unknown`.
- Do not use CoreWLAN predicate results as the primary security display. Show them as diagnostics.
- Calculate channel occupancy by MHz range, not by channel-number range.

### Supply-Chain and Release Security

- Initial version: no third-party runtime dependency, no auto-update, local build-and-run first.
- Future public artifacts must include notarized DMG/ZIP, checksum, provenance, and notarization log.
- Release jobs must run from protected signed tags; notarization secrets must be limited to the protected release environment.
- `Package.swift`, `Package.resolved`, release workflows, entitlements, and signing scripts require maintainer review.
- CI must detect SwiftPM binary targets, plugins, macros, unsafe flags, and remote binary artifacts.

### UX and Data Visualization

- Permission onboarding explains why Location Services permission is required.
- Include macOS desktop interactions in the design: keyboard shortcuts, toolbar, context menus, inspector, and column customization.
- Prefer native sidebar/table materials, semantic colors, and system-adaptive foreground styles.
- Export defaults to a privacy-preserving mode for SSID/BSSID.
- Scan status distinguishes stale results, last updated time, Wi-Fi off, zero networks, permission missing, and background paused.
- The table is the primary surface for inspection, sorting, and export. Charts are secondary analysis surfaces for congestion and history.
- Use Swift Charts for RSSI and history. Start channel occupancy with Swift Charts, then move that chart to Canvas if band-shape precision, hover behavior, or VoiceOver alternatives are insufficient.
- Consider accessibility and localization from the initial design.

## External References

- N/A - This requirement is the initial local source specification.

## Revision History

- **2026-05-23**: Removed PNG export from the Should list (Design Goals → Should, item 4). The CSV-and-PNG bullet is split so that CSV remains in scope and PNG export becomes its own Proposed requirement, [FR-8lgjh](FR-8lgjh-png-export-analysis-surface.md). Rationale: The initial implementation shipped CSV export only and PNG export was never started. Keeping a never-implemented "Should" inside this foundational spec made it harder to see which Should items were genuinely deferred versus actively worked on. Tracking PNG export as a separate Proposed FR makes its lifecycle (Proposed → Accepted → Implemented) explicit. The `Date` field above is preserved at its original value to avoid implying that the foundational spec itself was reauthored.
