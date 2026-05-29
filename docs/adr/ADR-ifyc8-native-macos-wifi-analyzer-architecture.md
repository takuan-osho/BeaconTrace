# Native macOS Wi-Fi Analyzer Architecture

## Metadata

- **ID**: ADR-ifyc8
- **Type**: Architecture Decision Record
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: N/A - Not yet assigned
- **Status**: Accepted
- **Date**: 2026-05-16

## Links

- **Analysis**: N/A - Initial specification is the project starting point
- **Requirements**: [FR-5nsmh](../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-q4h8s](ADR-q4h8s-xcode-app-shell-swiftpm-modules.md) refines app-product ownership for Xcode while preserving SwiftPM modules
- **Tasks**: [T-4ynzy](../tasks/T-4ynzy-build-native-macos-wifi-analyzer/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

BeaconTrace is a new macOS Wi-Fi analyzer. The implementation target is a
native Swift application, not a web app wrapped in a desktop shell and not a
local server with browser UI.

This ADR depends on the source requirement
[FR-5nsmh](../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md), which
was originally created as `docs/spec.md`. That requirement establishes the
architectural direction:

- SwiftUI for the application UI.
- CoreWLAN for Wi-Fi scanning.
- CoreLocation for Location Services authorization.
- Swift Charts and, only where required, SwiftUI Canvas for visualization.
- No third-party runtime dependency in the initial version.
- Local build-and-run in this repository as the initial delivery target.
- A repository-local run script and Codex environment configuration once the
  app target exists.
- Developer ID signing, hardened runtime, and notarization as future public
  distribution constraints that must not be blocked by early architecture.

This ADR turns that direction into a stricter implementation contract for AI
agents. It exists because a Wi-Fi analyzer touches OS privacy permissions,
hardware-facing APIs, periodic background work, data visualization, and release
signing. Those areas are easy to partially implement in a way that looks
plausible but fails as a macOS product.

## Decision

BeaconTrace will be implemented as a native Swift macOS application using
SwiftUI, CoreWLAN, CoreLocation, Swift Charts, Swift Testing, and Apple
platform tooling.

The initial architecture is:

```mermaid
flowchart TD
  App["BeaconTraceApp"]
  UI["SwiftUI Views"]
  Store["ScanStore @MainActor"]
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

The app will not embed Node, Python, Electron, pywebview, PyInstaller, a local
HTTP server, or third-party charting libraries in the initial version.

## Required Platform Baseline

The first implementation targets macOS 14 or newer.

Rationale:

- SwiftUI `@Observable`, modern `Table`, `NavigationSplitView`, and Charts
  support are good enough for the intended UI on macOS 14+.
- The app benefits from a smaller compatibility matrix while the CoreWLAN and
  CoreLocation behavior is being stabilized.
- macOS 13 and older are out of scope for the initial implementation. Adding
  support for an older macOS release requires a follow-up ADR because it
  affects state management and UI implementation.

## Goals

- Scan nearby Wi-Fi networks through CoreWLAN.
- Correctly integrate with macOS Location Services.
- Show SSID, BSSID, RSSI, band, channel, width, security, and connected status.
- Distinguish beacon / Information Element security classification from
  CoreWLAN predicate diagnostics.
- Provide manual scan and auto scan with a 3-10 second active interval.
- Stay responsive while scanning and rendering.
- Keep runtime supply-chain exposure near zero for the first version.
- Produce a macOS application that can be built and run from this repository in
  the initial stage.
- Keep the architecture compatible with future Developer ID signing, hardened
  runtime, notarization, and normal-user distribution.

## Non-Goals

- Connecting to Wi-Fi networks or managing saved networks.
- Reading passwords or keychain Wi-Fi secrets.
- Packet capture, monitor mode, frame injection, or passive sniffing.
- Menu-bar-only UX for the first version.
- Cross-platform support.
- Running a bundled local web server.
- Public distribution in the initial stage.

## Implementation Contract for AI Agents

Agents implementing BeaconTrace must preserve these boundaries:

1. OS-facing APIs live behind services.
   `CoreWLANScanner` and `LocationPermissionService` are the only layers that
   should directly touch CoreWLAN and CoreLocation in normal application code.

2. UI receives value models.
   Do not pass `CWNetwork`, `CWInterface`, `CLLocationManager`, or other
   framework objects directly into SwiftUI views.

3. Scanning is single-flight.
   A new scan must not start while a prior scan is still running. Manual scans
   never start a second CoreWLAN scan while one is in flight. If a manual
   request arrives during an auto scan, the scheduler records at most one
   pending manual scan and runs it after the active scan finishes.

4. Security classification is data-driven.
   Use `CWNetwork.informationElementData` as the main source for the displayed
   security label. Keep CoreWLAN `supportsSecurity(...)` output as a diagnostic
   field, not the primary truth.

5. Permissions are user-driven.
   Do not request Location Services immediately on launch. Request it from a
   user action such as the first scan or a permission view.
   `CoreWLANScanner` must not request authorization.

6. Charts are native first.
   Use Swift Charts. Add SwiftUI Canvas only for channel-shape rendering that
   Charts cannot express accurately.

7. Runtime dependencies start at zero.
   Do not add SwiftPM, npm, PyPI, or binary dependencies unless a new ADR
   explains why Apple frameworks are insufficient.

8. Release compatibility is not optional polish.
   Public distribution is not required initially, but entitlements, hardened
   runtime, notarization, and release verification must remain first-class
   architectural constraints so early implementation choices do not block them.

9. SwiftUI views are renderers.
   Do not start scans, parse beacon data, call CoreWLAN/CoreLocation, perform
   per-row asynchronous work, create unbounded tasks, or mutate history from
   `body`, cell renderers, or chart marks.

10. State ownership must match SwiftUI scene boundaries.
    `ScanStore` is app-wide process state. Per-window state stays in SwiftUI
    `@State`; `@SceneStorage` is allowed only for lightweight nonsensitive
    restoration such as band selection, sort descriptors, sidebar selection,
    and column visibility. Do not store SSID/BSSID search text, selected BSSID,
    scan snapshots, or history in `@SceneStorage`. Durable preferences use
    `SettingsStore` or `@AppStorage`.

11. Local run bootstrap is part of the initial architecture.
    After the app target is scaffolded, the repository must include
    `script/build_and_run.sh` and `.codex/environments/environment.toml` so the
    app has a documented local build-and-run path.

## Module Layout

The initial repository should be organized around a macOS Xcode app target like
this. Local Swift package modules may be added later for pure logic, but the
app bundle, `Info.plist`, entitlements, and launch target must remain explicit.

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
    ChannelInfo.swift
    SecurityInfo.swift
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
    Logger.swift
    SystemSettingsURL.swift
    Formatters.swift
BeaconTraceTests/
  InformationElementParserTests.swift
  SecurityClassificationTests.swift
  ChannelBlockCalculatorTests.swift
  ScanSchedulerTests.swift
script/
  build_and_run.sh
.codex/
  environments/
    environment.toml
```

The names are allowed to evolve, but the separation is not. UI, scheduling,
OS integration, parsing, and channel math must remain independently testable.
Define a `WiFiScanning` protocol whose async scan result contains only
`Sendable` value models, and a `@MainActor LocationAuthorizing` protocol for
permission state and prompting. Store and scheduler tests must inject fixtures
and fake services; only smoke tests may call real CoreWLAN or CoreLocation.

## Core Domain Models

The domain model should be value-based, `Sendable` where practical, and stable
enough to test without CoreWLAN.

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

`BSSID` should be a small validated value type rather than an arbitrary string
throughout the app. `CWNetwork.bssid` is optional, so missing BSSID must be
modeled explicitly rather than coerced into an invalid sentinel.
`NetworkObservationID` should prefer BSSID when it exists and use an explicit
ephemeral fallback when it does not. Hidden SSIDs should be represented as
`nil` or an explicit domain value and formatted as `(hidden)` only at the view
boundary. Missing BSSIDs should be formatted as `(unavailable)` only at the
view boundary.

`CoreWLANScanner` must convert `CWNetwork` and `CWInterface` data into
`Sendable` domain values before returning across actor boundaries. Framework
objects must not be stored in `ScanStore`, `ScanScheduler` state, fixtures, or
SwiftUI views.

## Scanning and Scheduling

`ScanScheduler` must be an actor. It owns scan cadence and prevents overlapping
work.

Required behavior:

- Manual scan: run as soon as possible.
- Active auto scan: default to 5 seconds, configurable within 3-10 seconds.
- Background or hidden window: pause or extend to at least 30 seconds.
- Missing permission: stop the schedule and surface a permission state.
- Scan failure: keep the previous successful snapshot visible and show a
  recoverable status.

Auto-scan cadence is completion-based: after each scan finishes, wait the
configured interval before starting the next scan. If a scheduled tick occurs
while scanning, coalesce it into at most one pending scan; never queue multiple
scans.

There is exactly one app-wide scan scheduler per process. Windows may own view
state such as nonsensitive selection, filters, sort order, and column
visibility, but they must not each create independent CoreWLAN scan loops.
State that contains SSID/BSSID text or selected BSSID stays memory-only unless
a future privacy decision explicitly permits persistence. Auto-scan remains
active only when at least one main window is visible and auto-scan is enabled;
otherwise it pauses or switches to the background cadence.

The scanner must record lightweight telemetry through OSLog:

- scan start and finish
- scan duration
- result count
- authorization state changes
- non-sensitive error categories

SSID and BSSID are potentially sensitive. Avoid logging them by default.

## Location Services

Location authorization must be modeled explicitly:

```swift
enum LocationAuthorizationState: Equatable, Sendable {
    case notDetermined
    case authorized
    case denied
    case restricted
    case unknown
}
```

`LocationPermissionService` is `@MainActor`, retains its `CLLocationManager`,
owns delegate callbacks, and exposes value authorization state to `ScanStore`.
`CoreWLANScanner` may require an already-authorized state or return
`ScanError.permissionRequired`, but it must not initiate a permission prompt
from scan execution.

The Debug and Release app targets must include both location usage strings in
the built app bundle:

```xml
<key>NSLocationUsageDescription</key>
<string>BeaconTrace uses Location Services only to let macOS return nearby Wi-Fi network names and access point identifiers. Scan results stay on this Mac unless you export them.</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>BeaconTrace uses Location Services only to let macOS return nearby Wi-Fi network names and access point identifiers. Scan results stay on this Mac unless you export them.</string>
```

`LocationPermissionService` must not call `requestWhenInUseAuthorization()`
unless these keys are present in the built app bundle.

The sandboxed release configuration must include:

```xml
<key>com.apple.security.app-sandbox</key>
<true/>
<key>com.apple.security.personal-information.location</key>
<true/>
```

The app must provide a path to open the relevant System Settings pane when
permission is denied or restricted. It must not instruct normal users to bypass
Gatekeeper or modify quarantine attributes.

## Security Classification

The displayed security label must come from Information Element parsing.

Minimum classification support:

| Beacon evidence | Display |
| --- | --- |
| no WPA or RSN IE, and no other privacy or legacy security evidence | Open |
| no WPA or RSN IE, but legacy privacy or incomplete evidence exists | Legacy/Unknown |
| WPA vendor IE only | WPA-Personal |
| RSN IE with PSK AKM | WPA2-Personal |
| RSN IE with SAE AKM | WPA3-Personal |
| RSN IE with PSK and SAE AKMs | WPA2/WPA3-Personal |
| WPA vendor IE and RSN IE | WPA/WPA2-Personal |
| malformed or unknown IE | Unknown |

Additional enterprise, OWE, and vendor-specific classifications may be added
when test fixtures exist. Do not collapse unknown or malformed data into a
false precise label.

CoreWLAN `supportsSecurity(...)` results should be retained as diagnostics
because they can help debug macOS behavior, but they must not override parsed
beacon evidence without a documented rule.

## Channel and Band Modeling

Channel rendering must not assume that every network is a symmetric shape
around the primary channel.

`ChannelBlockCalculator` must cover:

- 2.4 GHz 20 MHz channels and overlap.
- 5 GHz 20/40/80/160 MHz channel blocks.
- 6 GHz channel numbering and block width.
- Unknown width fallback.
- Invalid or unsupported channel data.

The first chart implementation may use Swift Charts. If the result cannot
faithfully show channel occupancy, the channel occupancy chart should switch to
a small custom `Canvas` while the rest of the charts remain in Swift Charts.

## UI Architecture

The main scene uses `WindowGroup` and `NavigationSplitView`.

Required first-screen areas:

- toolbar with scan, auto-scan toggle, export, and search/filter controls
- sidebar with band and security filters
- scan status and permission state
- summary of current scan
- channel occupancy visualization
- RSSI or signal visualization
- network table
- optional detail inspector for the selected network

Use native macOS controls and dense information layout. BeaconTrace is an
analysis tool, not a marketing site. Avoid decorative hero layouts.
Prefer system-adaptive colors, semantic foreground styles, native sidebar and
table materials, and toolbar / command-menu exposure for primary actions.
Avoid fixed light backgrounds or opaque custom root-pane fills unless a later
design decision explicitly requires them.

The table must include at least:

- SSID
- BSSID
- connected state
- RSSI
- band
- channel
- width
- parsed security
- CoreWLAN diagnostic security
- last observed time

## Export

CSV export is acceptable in the first version. PNG export may follow after the
chart implementation stabilizes.

When sandboxed, file export must use user-selected write access:

```xml
<key>com.apple.security.files.user-selected.read-write</key>
<true/>
```

Exported CSV should include a generated timestamp and should avoid exporting
extra host or user identifiers that are not already visible in the table.
CSV export must offer a privacy-preserving mode that redacts SSID and BSSID by
default for support and debug sharing. Raw SSID/BSSID export may be available
only through an explicit user choice in the export sheet, with copy explaining
that these identifiers can reveal location.

## Performance Requirements

BeaconTrace must remain responsive during repeated scans.

Initial performance budgets:

| Operation | Budget |
| --- | --- |
| UI update after scan completion | under 100 ms for 200 networks |
| scan scheduling overhead | under 10 ms excluding CoreWLAN scan time |
| table filtering and sorting | under 50 ms for 1,000 retained rows |
| history retention | 15 minutes, max 300 snapshots, max 60,000 observations |
| active auto scan interval | 5 seconds default, never below 3 seconds |

Implementation rules:

- Do CoreWLAN scan work off the main actor.
- Do `CWNetwork` conversion, Information Element parsing, channel block
  calculation, sorting preparation, and history append off the main actor.
- Publish only immutable value snapshots and derived view state to the main
  actor.
- Diff or replace snapshots intentionally; avoid per-cell asynchronous work.
- Keep scan history bounded by both time and count.
- Store compact history samples for charts, not full diagnostic payloads, unless
  the user explicitly exports the current snapshot.
- Avoid logging per-network records in normal operation.
- Use Instruments if UI updates become visibly delayed.

Deterministic performance tests must use fixture snapshots for 200 and 1,000
networks. They must measure snapshot publication, filter/sort derivation, and
history append while excluding CoreWLAN scan time. Runtime builds must emit
OSLog signposts for scan, parse, history append, and main-actor publish.

## Privacy and Data Handling

Wi-Fi scan results can reveal a user's location and nearby devices. Treat SSID
and BSSID as sensitive local data.

Required behavior:

- No network upload in the initial version.
- No analytics SDK in the initial version.
- No crash reporter with automatic payload upload in the initial version.
- Scan history remains memory-only in the initial version.
- Do not store SSID/BSSID search text, selected BSSID, scan snapshots, or scan
  history in `@SceneStorage` or `@AppStorage` in the initial version.
- Local logs must avoid SSID and BSSID by default.
- Export requires explicit user action.
- Screenshots and UI rendering checks should use fixture data, not real scan
  data.

If future work adds telemetry, sync, persisted scan history, recent export
tracking, or raw SSID/BSSID persistence across launches, it requires a separate
ADR.

## Supply-Chain Policy

Initial runtime dependency policy:

| Dependency class | Policy |
| --- | --- |
| Apple frameworks | Allowed |
| SwiftPM source package | Requires follow-up ADR |
| SwiftPM binary target | Prohibited unless separately justified |
| Swift macro or build plugin | Prohibited unless separately justified |
| npm / pnpm / yarn | Prohibited for app runtime |
| PyPI / Python runtime | Prohibited for app runtime |
| Electron / webview shell | Prohibited |

If a dependency is added later, the ADR must answer:

- Why Apple frameworks are insufficient.
- Whether the package executes code at build time.
- How versions are pinned.
- How the package is audited.
- Whether it changes app signing, notarization, or sandbox behavior.

CI must include a dependency-policy check that fails on new SwiftPM binary
targets, package plugins, macros, unsafe compiler/linker flags, or remote
binary artifacts unless the change references an accepted ADR and designated
maintainer review.

## Local Build and Future Release Gate

The initial delivery target is a repository-local app that can be built and run
by a developer on macOS 14 or newer. A notarized public artifact is not required
for the first implementation phase.

Once the app target exists, the repository must include `script/build_and_run.sh`
and `.codex/environments/environment.toml` so local agents and the Codex app can
run the same documented build-and-launch path.

Even before public distribution exists, the project must avoid choices that
would make future Developer ID distribution difficult:

- Do not require Node, Python, Electron, a local server, or unsigned helper
  executables in the app runtime.
- Keep Info.plist keys and entitlements explicit in Debug and Release
  configurations.
- Keep OS-facing APIs behind services so release entitlement behavior can be
  smoke-tested without redesigning the app.
- Keep dependency policy and CI secret isolation in place before adding any
  release automation.

Public distribution builds must use:

- Developer ID Application signing.
- Hardened Runtime.
- App Sandbox unless a concrete CoreWLAN limitation is proven and documented.
- Notarization.
- Stapling.

When public distribution work begins, release verification commands should
include:

```sh
codesign --verify --deep --strict --verbose=2 BeaconTrace.app
codesign -dvvv --entitlements :- BeaconTrace.app
spctl -a -vv -t exec BeaconTrace.app
xcrun stapler validate BeaconTrace.app
```

Once release automation exists, CI must fail if release entitlements do not
include the expected sandbox, location, and user-selected file access keys for
the chosen distribution profile.

When signing and notarization credentials are introduced, they must be
available only to the protected release job. Pull request, fork, and ordinary
CI jobs must not receive Developer ID certificates, notarization credentials,
or release upload tokens.

The project must not document `xattr -d com.apple.quarantine` as a normal user
installation path.

## Testing Strategy

The project must distinguish deterministic tests from real-device smoke tests.
Deterministic unit, integration, and performance-style tests must use Swift
Testing (`import Testing`) rather than XCTest. Use `@Test`, `#expect`,
`#require`, `confirmation`, and traits. Test suites should be structs by
default, must not inherit from `XCTestCase`, and must not use `XCTAssert*` APIs.

Swift Testing runs tests in parallel by default, so tests must inject fixtures
and fake services instead of sharing mutable global state or depending on real
Wi-Fi hardware. Mark tests `@MainActor` only when they genuinely validate
main-actor store or view-rendering behavior.

Required deterministic tests:

- Information Element parser fixtures.
- Security classification matrix.
- Channel block calculator for 2.4/5/6 GHz.
- Scan scheduler single-flight behavior.
- Store filtering and sorting.
- CSV export redaction and raw export modes.
- Performance fixtures for 200 and 1,000 networks.
- Permission-state view rendering with fixture states.

Manual or hardware-dependent smoke tests:

- Location Services prompt.
- Scan success on a real Mac with Wi-Fi enabled.
- Denied permission recovery path.
- Connected AP highlighting.
- OSLog output contains scan counts and errors but no SSID/BSSID by default.

Future public distribution smoke tests:

- Signed app launch.
- Notarized artifact verification.

CI should not fail simply because a runner cannot scan Wi-Fi. Hardware tests
should be explicit smoke tests, not hidden assumptions inside unit tests.

Do not add XCTest targets in the initial implementation. If future UI
automation becomes necessary, record it in a follow-up ADR because Swift
Testing does not provide UI automation APIs. Do not use XCTest for parser,
classifier, scheduler, store, export, or performance fixture tests.

## Rejected Alternatives

### Electron or WebView App

Rejected because BeaconTrace needs native privacy permission handling,
low-friction signing, native tables, native charts, and a small dependency
surface. A web stack would add npm and browser-shell risk without providing a
core advantage for the first version.

### Python or Node Helper Process

Rejected because Location Services, error propagation, signing, packaging, and
supply-chain risk become more complex. CoreWLAN is directly available from
Swift.

### CoreWLAN Security Predicate as Primary Truth

Rejected because mixed and transition networks can be ambiguous. Parsed beacon
Information Elements provide a more inspectable source for the displayed
security label. CoreWLAN predicate output remains valuable as diagnostics.

### Third-Party Charting Library

Rejected for the initial version because Swift Charts is sufficient for RSSI,
history, and first-pass channel views. If channel occupancy requires a custom
shape, SwiftUI Canvas is a smaller addition than a new dependency.

### Menu-Bar-Only App

Rejected for the initial version because the product is table and chart heavy.
A menu bar companion can be considered later after the main window experience
is stable.

## Consequences

Positive:

- Smaller runtime attack surface.
- Better alignment with macOS privacy and release requirements.
- Faster initial iteration because the first delivery target is local
  build-and-run rather than public packaging.
- Easier debugging through native OSLog and Instruments.
- Cleaner implementation tasks for AI agents because OS APIs, parsing, UI, and
  scheduling have explicit boundaries.

Negative:

- Requires Swift/macOS expertise rather than web-stack familiarity.
- Hardware-dependent behavior still needs manual smoke testing.
- Swift Charts may not be enough for accurate Wi-Fi channel-shape rendering.
- App Sandbox plus CoreWLAN behavior must be verified on real release builds.

## External References

- CoreWLAN `CWInterface.scanForNetworks(withName:)` returns
  `Set<CWNetwork>`, throws on failure, and blocks for the duration of the scan:
  <https://developer.apple.com/documentation/corewlan/cwinterface/scanfornetworks(withname:)>
- CoreWLAN `CWNetwork.informationElementData` contains Information Element data
  from beacon or probe response frames:
  <https://developer.apple.com/documentation/corewlan/cwnetwork/informationelementdata>
- CoreWLAN `CWNetwork.bssid` is optional:
  <https://developer.apple.com/documentation/corewlan/cwnetwork/bssid>
- `NSLocationUsageDescription` is required for macOS apps that access location
  information:
  <https://developer.apple.com/documentation/bundleresources/information-property-list/nslocationusagedescription>
- `CLLocationManager.requestWhenInUseAuthorization()` requires a foreground app
  prompt path and uses `NSLocationWhenInUseUsageDescription` prompt text:
  <https://developer.apple.com/documentation/corelocation/cllocationmanager/requestwheninuseauthorization()>
- The Location entitlement controls whether the app may access Location
  Services:
  <https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.personal-information.location>
- SwiftUI `SceneStorage` is per-scene storage, should stay lightweight, and
  should not be used for sensitive data:
  <https://developer.apple.com/documentation/swiftui/scenestorage>
- Swift Testing defines `@Test`, `#expect`, `#require`, confirmations,
  traits, and migration guidance from XCTest:
  <https://developer.apple.com/documentation/testing>

## Quality Bar Before Implementation Starts

Before feature implementation begins, the repository should have:

- An Xcode macOS app target layout that matches this ADR's boundaries.
- A minimal app target that launches on macOS.
- `script/build_and_run.sh` and `.codex/environments/environment.toml` for the
  documented local run path.
- Entitlements and Info.plist keys present in Debug and Release configurations.
- Fixture-based Swift Testing tests for parsing and channel math.
- A deterministic Swift Testing test target that does not require Wi-Fi
  hardware.
- A documented manual smoke-test checklist.
- CI that builds and runs deterministic tests without requiring Wi-Fi hardware.
- A documented local build-and-run path for macOS 14 or newer.

## Resolved Decisions

- BeaconTrace targets macOS 14 or newer for the initial implementation.
- Initial delivery is local build-and-run from this repository. Public
  distribution is deferred, but the architecture must remain compatible with
  future Developer ID signing, hardened runtime, notarization, and normal-user
  distribution.

## Open Questions

- Does App Sandbox interfere with required CoreWLAN scanning behavior in the
  signed release artifact?
- Which subset of enterprise, OWE, and vendor-specific security modes should
  be shown in version 1?
- Should a post-v1 feature persist scan history across launches, and if so
  what redaction and retention policy should it use?

These questions must not block the initial architecture. They should be
resolved by focused follow-up ADRs or implementation tickets when the product
scope is narrowed.
