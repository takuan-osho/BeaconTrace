# BeaconTrace

A native macOS Wi-Fi analyzer that shows what's actually on the air — without sending a packet anywhere.

[![Platform](https://img.shields.io/badge/platform-macOS%2015%2B-blue)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/swift-6.3-orange)](https://swift.org)
[![License: AGPL v3](https://img.shields.io/badge/license-AGPL%20v3-blue)](https://www.gnu.org/licenses/agpl-3.0)

## Why I asked Codex to create BeaconTrace?

I discovered that macOS-native technologies (e.g. CoreWLAN) can analyze Wi-Fi information, but there were no readily available software solutions that seemed suitable for casual use on macOS.

## Features

- Scan nearby Wi-Fi networks on 2.4 GHz, 5 GHz, and 6 GHz
- RSSI, BSSID, channel, bandwidth, and IE-derived security per network
- Manual scan and auto-scan at a 3–10 second interval (single-flight, no overlap)
- Short-term RSSI history and channel-occupancy curves via Swift Charts
- Filter by SSID, BSSID, band, and security
- CSV export
- Privacy-mode redaction for screenshots and screen sharing
- Fixture mode for development without real hardware

<img width="2793" height="2073" alt="CleanShot 2026-05-23@2x" src="https://github.com/user-attachments/assets/b8017642-3584-4bb5-83c8-452c536619bc" />

> [!NOTE]
> This software is primarily written by AI agents (Codex and others).

> [!WARNING]
> BeaconTrace is alpha-stage software. Behavior, file formats, and CLI flags may change without notice. Not recommended for production use.

> [!IMPORTANT]
> Because of its strongly experimental nature, this project does not currently accept pull requests or issues.

## Requirements

- macOS 15 (Sequoia) or later
- Xcode with Swift 6.2 or later installed at `/Applications/Xcode.app` (the script falls back to this automatically)
- A Mac with a working Wi-Fi interface (or use fixture mode)

## Quick start

```sh
git clone https://github.com/takuan-osho/BeaconTrace.git
cd BeaconTrace
./script/build_and_run.sh
```

The script builds the Swift package, stages `dist/BeaconTrace.app`, writes the bundle `Info.plist` with the Location Services usage strings, stops any running BeaconTrace process, and launches the fresh bundle.

On first launch, macOS will ask for Location permission. BeaconTrace needs it solely so that CoreWLAN can return SSIDs and BSSIDs — no location is logged or transmitted.

## Usage

### Run modes

```sh
./script/build_and_run.sh             # normal launch
./script/build_and_run.sh --fixture   # launch with synthetic networks (no real Wi-Fi needed)
./script/build_and_run.sh --logs      # launch and stream process logs
./script/build_and_run.sh --telemetry # launch and stream OSLog subsystem logs
./script/build_and_run.sh --debug     # open the staged binary in lldb
./script/build_and_run.sh --verify    # launch and confirm the process is alive
```

### Exporting

Use the **Export CSV** toolbar button to save the current (filtered) table as CSV. Sensitive identifiers can be redacted. Files are written to a location you choose; nothing is uploaded.

## Development

### Test

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
```

Tests are written with [Swift Testing](https://developer.apple.com/xcode/swift-testing/). The local Command Line Tools developer directory cannot build this package reliably, which is why a full Xcode install is required.

### Xcode app

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project BeaconTrace.xcodeproj -scheme BeaconTrace -configuration Debug build
```

The checked-in Xcode project owns the macOS app product settings, AppIcon asset catalog, localized `InfoPlist.strings`, signing entitlements, SwiftUI preview entry point, and shared `BeaconTrace` app scheme. The app target is intentionally thin and imports the local `BeaconTraceFeature` SwiftPM product. `script/build_and_run.sh` remains a supported SwiftPM staging path for local smoke checks, but it is not a release packaging path.

### Project layout

```
Sources/
  BeaconTraceCore/      # Pure logic: models, IE parsers, channel plan, analysis
  BeaconTraceFeature/   # Testable app feature code: SwiftUI views, stores, services
  BeaconTrace/          # SwiftPM compatibility executable wrapper target source
BeaconTraceApp/         # Xcode app shell, app assets, localized InfoPlist strings
Config/                 # Xcode build settings and entitlements
Tests/
  BeaconTraceTests/     # Swift Testing suites
script/                 # build_and_run.sh and verification helpers
docs/                   # TDL documents: analysis, requirements, ADRs, tasks
```

> Note: This layout reflects the current structure and is likely to evolve as the project grows.

### Architecture in one diagram

```
SwiftUI Views  ──▶  ScanStore (@Observable, @MainActor)
                          │
                          ├─▶ LocationPermissionService
                          └─▶ ScanScheduler (actor)
                                     │
                                     └─▶ CoreWLANScanner ─▶ InformationElementParser
                                                          ─▶ ChannelPlan
```

> Note: This diagram captures the current architecture and is likely to evolve as the project grows.

The full architecture, including layer responsibilities and decision rationale, lives in [`docs/adr/`](docs/adr/). The overall documentation structure is described in [`docs/README.md`](docs/README.md).

## Contributing

As noted at the top of this README, this project does not currently accept external pull requests or issues while it remains an experimental, AI-agent-driven codebase. This may change in the future; until then, please feel free to fork and explore on your own.

## Acknowledgements

BeaconTrace stands on the shoulders of work done by many others:

- **Apple** for CoreWLAN, CoreLocation, SwiftUI, Swift Charts, and Swift Testing — the entire app is a thin shell over these frameworks.
- The **IEEE 802.11 working group** and the public documentation around RSN, WPA, and RSNX Information Elements, which make evidence-based security display possible at all.
- Prior-art Wi-Fi analyzers that established the visual vocabulary this project borrows from.
- OpenAI's [Codex](https://github.com/openai/codex) and its app.
- The maintainers of the **Traceable Development Lifecycle (TDL)** practice.
- Agent skills and AGENT.md
  - OpenAI's [Build macOS Apps Plugin](https://github.com/openai/plugins/tree/main/plugins/build-macos-apps)
  - [sosumi.ai](https://sosumi.ai/)
  - [twostraws/SwiftAgents](https://github.com/twostraws/SwiftAgents)
    - My AGENTS.md is derived from it.
  - [twostraws/SwiftUI-Agent-Skill](https://github.com/twostraws/SwiftUI-Agent-Skill)
  - [twostraws/Swift-Concurrency-Agent-Skill](https://github.com/twostraws/Swift-Concurrency-Agent-Skill)
  - [twostraws/Swift-Testing-Agent-Skill](https://github.com/twostraws/Swift-Testing-Agent-Skill)


In particular, the following software and article by [acidlemon](https://github.com/acidlemon) were invaluable references during implementation, and I am deeply grateful for them:

- [acidlemon/wifi-analyzer](https://github.com/acidlemon/wifi-analyzer)
- ["最近のmacOSでも使えるWifiネットワーク情報可視化ツールの作り方" — Kayac Tech Blog](https://techblog.kayac.com/wifi-analyzer-on-mac)

## License

BeaconTrace is licensed under the [GNU Affero General Public License v3.0](LICENSE).
