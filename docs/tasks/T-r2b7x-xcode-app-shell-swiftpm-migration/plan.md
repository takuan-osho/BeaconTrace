# Xcode App Shell And SwiftPM Migration Plan

## Metadata

- **ID**: T-r2b7x
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: macOS architecture reviewer, build/release reviewer, TDL reviewer, QA reviewer
- **Status**: Completed
- **Date**: 2026-05-29

## Links

- **Analysis**: [AN-x2p7k](../../analysis/AN-x2p7k-xcode-shell-swiftpm-migration-analysis.md)
- **Requirements**: [FR-m6v9d](../../requirements/FR-m6v9d-xcode-app-shell-swiftpm-modules.md), [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-q4h8s](../../adr/ADR-q4h8s-xcode-app-shell-swiftpm-modules.md), [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-r2b7x design](design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Implementation is local on `dev/implement-xcode-swiftpm-integration`

## Phases

### Phase 1: Documentation And Review Gate

Status: Completed.

1. Completed - Create `AN-x2p7k`, `FR-m6v9d`, `ADR-q4h8s`, and `T-r2b7x`.
2. Completed - Update `docs/README.md` trace index.
3. Completed - Run multi-persona documentation review with TDL, macOS
   architecture, build/release, and QA reviewers.
4. Completed - Fix accepted findings and re-review until no actionable findings
   remain.

### Phase 2: Tooling Spike

Status: Completed.

1. Completed - Record `xcode-select -p` and
   `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun --find xcodebuild`.
2. Completed - Record `xcodebuildmcp --help` and `xcodebuildmcp tools` output
   relevant to the migration.
3. Completed - Generate a temporary macOS scaffold outside the repository.
4. Completed - Inspect scaffolded project, scheme, config, entitlements, and
   asset catalog structure.
5. Completed - Decide the exact project/workspace file layout for BeaconTrace.
6. Completed - Record any XcodeBuildMCP, Xcode, DerivedData, or SwiftPM cache
   permission caveats.
7. Completed - Remove or explicitly label any placeholder `BeaconTrace.xcodeproj`
   that lacks `project.pbxproj`; do not count discovery of that placeholder as
   validation.
8. Completed - Record whether XcodeBuildMCP macOS build/run/test commands use
   explicit project/scheme flags or a configured defaults profile.

### Phase 3: Module Boundary Preparation

Status: Completed.

1. Completed - Audit imports and source ownership for `Sources/BeaconTrace`.
2. Completed - Decide whether to introduce `BeaconTraceFeature` or a differently
   named app-feature SwiftPM library target.
3. Completed - Move testable app feature code into the chosen SwiftPM library
   target without changing behavior.
4. Completed - Switch tests that currently import the SwiftPM executable target to
   import library products instead.
5. Completed - Leave the SwiftPM executable target as a thin compatibility
   `@main` wrapper.
6. Completed - Keep one app entry point per build path.
7. Completed - Add or adjust tests if target import boundaries change.

### Phase 4: Xcode App Shell

Status: Completed.

1. Completed - Add the Xcode project or workspace.
2. Completed - Add the `BeaconTrace.app` target.
3. Completed - Add app-product resources such as `Assets.xcassets` and AppIcon
   placeholders or final icon files.
4. Completed - Keep Xcode-owned asset catalogs outside SwiftPM target source
   paths, or explicitly exclude them from `Package.swift` with warning-free
   SwiftPM validation.
5. Completed - Add `Info.plist` settings or generated Info.plist build settings.
6. Completed - Add Debug and Release entitlements.
7. Completed - Link local SwiftPM package products.
8. Completed - Add and share the `BeaconTrace` scheme.
9. Completed - Use explicit XcodeBuildMCP project and scheme flags instead of session defaults.

### Phase 5: Compatibility And Documentation

Status: Completed.

1. Completed - Keep `script/build_and_run.sh` working or update it as a
   compatibility wrapper only after the Xcode path is validated.
2. Completed - Update README development instructions with both current and new
   validated paths.
3. Completed - Do not update `.codex/environments/environment.toml`; the Codex
   Run action remains on the SwiftPM staging path until a separate change moves
   it to Xcode build/run.
4. Completed - Document any temporary differences between SwiftPM-staged and
   Xcode-built app bundles.
5. Completed - Treat `script/build_and_run.sh` as launch-only/non-release unless
   it passes the same signing, entitlement, and resource checks as the Xcode
   bundle.

### Phase 6: Verification And Closure

Status: Completed.

1. Completed - Run SwiftPM tests with the Xcode toolchain.
2. Completed - Run path-parameterized localization resource verification against
   the SwiftPM-staged app and Xcode-built app; include a negative check for
   missing `en.lproj`, `ja.lproj`, or required localization files.
3. Completed - Run XcodeBuildMCP project discovery and reject unreadable
   placeholder projects.
4. Completed - Run XcodeBuildMCP scheme listing.
5. Completed - Build the Xcode app target.
6. Completed - Run Xcode scheme tests through the shared `BeaconTrace` scheme.
7. Completed - Inspect built bundle metadata and entitlements with `PlistBuddy`,
   `plutil`, XcodeBuildMCP build settings, `codesign --verify --deep --strict
   --verbose=2 <App>`, and `codesign -d --entitlements :- <App>`.
8. Completed - Run normal launch smoke from the verified workflow.
9. Completed - Launch fixture mode from the verified workflow.
10. Completed - Record one failure-path check for denied/unavailable Location
   Services or no Wi-Fi interface.
11. Completed - Run review from TDL, macOS architecture, build/release, and QA
   perspectives.
12. Completed - Fix accepted findings and re-run affected checks.
13. Completed - Update this plan's validation log and status.

## Rollback And Go/No-Go Gates

| Gate | Go criteria | No-go response |
| --- | --- | --- |
| Before source moves | Current SwiftPM tests, current localization verifier, and script launch behavior are recorded | Do not move source files |
| After module split | Tests import library products, SwiftPM executable is a thin wrapper, and `swift test` passes without unhandled asset warnings | Revert the module split before adding Xcode project dependencies |
| After Xcode shell | Readable project, shared scheme, Debug build, app-product oracle, resource verifier, and entitlement checks pass | Keep SwiftPM/script path primary and mark Xcode shell experimental |
| Before Codex run-path change | Xcode path passes build, normal launch smoke, deterministic fixture launch, resource checks, and app-product oracle | Leave `.codex/environments/environment.toml` on the current SwiftPM staging path |

## App-Product Oracle

| Property | Expected value or policy | Required check |
| --- | --- | --- |
| Bundle identifier | `com.takuan-osho.BeaconTrace` unless changed by later requirement | `/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' <App>/Contents/Info.plist` |
| Executable | `BeaconTrace` | `/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' <App>/Contents/Info.plist` |
| App name | `BeaconTrace` | `/usr/libexec/PlistBuddy -c 'Print :CFBundleName' <App>/Contents/Info.plist` |
| Minimum macOS | macOS 15 or newer | `/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' <App>/Contents/Info.plist` and XcodeBuildMCP build settings |
| Usage strings | Location Services usage text present and localized per selected resource model | `plutil -p <App>/Contents/Info.plist` and localization verifier |
| App icon | Xcode-owned AppIcon referenced and compiled to bundle resources | XcodeBuildMCP build settings and bundle inspection |
| Entitlements | Debug and Release entitlements explicit | `codesign -d --entitlements :- <App>` and XcodeBuildMCP build settings for `CODE_SIGN_ENTITLEMENTS` |
| Hardened runtime | Debug and Release policy recorded without claiming notarization readiness | XcodeBuildMCP build settings for `ENABLE_HARDENED_RUNTIME` |

## Acceptance Criteria

- TDL chain is complete and linked from `docs/README.md`.
- A temporary scaffold is used only for reference and does not overwrite the
  existing tree directly.
- Xcode app target exists and builds `BeaconTrace.app`.
- SwiftPM module/test workflow remains valid.
- There is no duplicate ownership of reusable source files.
- There is no ambiguous duplicate `@main` entry point in a single build graph.
- Resource ownership is documented and verified.
- `script/build_and_run.sh` remains available or has a documented transition
  path after verification.
- XcodeBuildMCP discovery and scheme/build commands are documented with
  results.
- The shared `BeaconTrace` Xcode scheme has a test action that runs the existing
  Swift Testing suite from Xcode.
- Xcode Preview opens from the checked-in app project and renders the
  fixture-backed preview.
- Release readiness is not overstated; Release records Developer ID and
  hardened-runtime policy but is not claimed notarization-ready.
- Rollback gates are satisfied before the next migration phase proceeds.

## Validation Log

- 2026-05-29 - Created the Xcode app shell plus SwiftPM modules TDL chain to
  guide Scenario D migration before implementation.
- 2026-05-29 - First multi-persona review found gaps in Xcode project validity,
  target-contract acceptance, asset placement, bundle/signing oracles,
  localization verification, runtime gates, rollback gates, and trace status.
  Updated the TDL chain to make those checks explicit before re-review.
- 2026-05-29 - Local verification after document updates: `git diff --check`
  passed; stale-status searches for `T-r2b7x` returned no matches;
  `script/verify_localization_resources.sh` passed; `swift test` and
  `xcodebuildmcp swift-package test --package-path .` passed 181 tests. Both
  SwiftPM test paths still reported the then-current baseline warning for
  unhandled `Sources/BeaconTrace/Assets.xcassets`, which is why this plan
  requires Xcode-owned asset catalogs to move outside SwiftPM target paths or be
  explicitly excluded with warning-free validation before the Xcode shell is
  accepted. The 2026-05-31 implementation moved app assets to
  `BeaconTraceApp/Assets.xcassets` and removed that warning.
- 2026-05-31 - Implemented `BeaconTraceFeature` as the SwiftPM library target
  for testable app feature code, left `Sources/BeaconTrace` as a thin
  compatibility executable wrapper, and switched tests to import
  `BeaconTraceFeature`. `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test`
  passed 181 tests without unhandled app-asset warnings.
- 2026-05-31 - Added `BeaconTrace.xcodeproj` with a thin macOS app target,
  shared `BeaconTrace` scheme, app-owned `BeaconTraceApp/Assets.xcassets`,
  localized app `InfoPlist.strings`, generated Info.plist build settings, and
  explicit Debug/Release entitlements in `Config/BeaconTrace.entitlements`.
  Xcode-owned assets now live outside SwiftPM target source paths. The source
  `Localizable.xcstrings` remains the catalog of record and is excluded from
  SwiftPM resource processing to avoid duplicate Xcode package outputs; the
  generated `Localizable.strings` files are the bundled runtime resources.
  App permission-prompt strings are owned only by `BeaconTraceApp/*.lproj`;
  `script/build_and_run.sh` copies those app-owned strings into
  `dist/BeaconTrace.app`. The SwiftPM app executable product is named
  `BeaconTraceSwiftPM` so Xcode's scheme menu has a single `BeaconTrace` app
  scheme.
- 2026-05-31 - Tooling evidence: `xcode-select -p` returned
  `/Library/Developer/CommandLineTools`; `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun --find xcodebuild`
  returned `/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild`;
  `xcodebuildmcp --help`, `xcodebuildmcp tools`, and
  `xcodebuildmcp project-scaffolding scaffold-macos --help` were recorded.
  A temporary scaffold was generated at `/private/tmp/BeaconTraceScaffold` and
  inspected only as a reference.
- 2026-05-31 - XcodeBuildMCP project discovery with absolute
  `--workspace-root` and `--scan-path` found exactly one project,
  `BeaconTrace.xcodeproj`, and no workspaces. `BeaconTrace.xcodeproj/project.pbxproj`
  is checked in, replacing the previous placeholder directory. Scheme listing
  against the project listed `BeaconTrace`, `BeaconTraceCore`,
  `BeaconTraceFeature`, and `BeaconTraceSwiftPM`; the shared app scheme is the
  single `BeaconTrace` app scheme.
- 2026-05-31 - Xcode.app was launched with `open -a Xcode
  BeaconTrace.xcodeproj` and inspected through Computer Use. The project opened
  as `BeaconTrace — BeaconTrace.xcodeproj`; Project Navigator showed the
  `BeaconTrace` project and local `BeaconTrace` package dependency; the target
  editor showed target `BeaconTrace`, supported destination Mac/macOS, minimum
  deployment macOS 15.0, display name `BeaconTrace`, bundle identifier
  `com.takuan-osho.BeaconTrace`, version `0.1.0`, build `1`, AppIcon
  `AppIcon`, linked `BeaconTraceFeature`, active scheme `BeaconTrace`, and run
  destination `My Mac`.
- 2026-05-31 - Reproducible command transcript for implementation validation:
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test`;
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuildmcp project-discovery discover-projects --workspace-root /Users/taku/ghq/github.com/takuan-osho/BeaconTrace --scan-path /Users/taku/ghq/github.com/takuan-osho/BeaconTrace --max-depth 3 --output json`;
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuildmcp project-discovery list-schemes --project-path BeaconTrace.xcodeproj --output json`;
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuildmcp macos build --project-path BeaconTrace.xcodeproj --scheme BeaconTrace --configuration Debug --derived-data-path .xcode-derived/MCPBuild --extra-args ARCHS=arm64 --output json`;
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project BeaconTrace.xcodeproj -scheme BeaconTrace -showBuildSettings`;
  `/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' .xcode-derived/MCPBuild/Build/Products/Debug/BeaconTrace.app/Contents/Info.plist`;
  `/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' .xcode-derived/MCPBuild/Build/Products/Debug/BeaconTrace.app/Contents/Info.plist`;
  `/usr/libexec/PlistBuddy -c 'Print :CFBundleName' .xcode-derived/MCPBuild/Build/Products/Debug/BeaconTrace.app/Contents/Info.plist`;
  `/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' .xcode-derived/MCPBuild/Build/Products/Debug/BeaconTrace.app/Contents/Info.plist`;
  `plutil -p .xcode-derived/MCPBuild/Build/Products/Debug/BeaconTrace.app/Contents/Info.plist`;
  `codesign --verify --deep --strict --verbose=2 .xcode-derived/MCPBuild/Build/Products/Debug/BeaconTrace.app`;
  `codesign -d --entitlements :- .xcode-derived/MCPBuild/Build/Products/Debug/BeaconTrace.app`;
  `script/verify_localization_resources.sh .xcode-derived/MCPBuild/Build/Products/Debug/BeaconTrace.app`;
  `script/build_and_run.sh --verify-fixture`;
  `script/build_and_run.sh --verify`;
  `script/build_and_run.sh --verify-location-denied`;
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuildmcp macos build-and-run --project-path BeaconTrace.xcodeproj --scheme BeaconTrace --configuration Debug --derived-data-path .xcode-derived/MCPRun --extra-args ARCHS=arm64 --launch-args --fixture-mode --output json`;
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuildmcp macos build-and-run --project-path BeaconTrace.xcodeproj --scheme BeaconTrace --configuration Debug --derived-data-path .xcode-derived/MCPDenied --extra-args ARCHS=arm64 --launch-args --simulate-location-denied --output json`;
  and `open -a Xcode BeaconTrace.xcodeproj` followed by Computer Use
  inspection. The negative localization check copied the Xcode app to
  `/private/tmp/BeaconTraceLocalizationNegative.app`, removed
  `Contents/Resources/BeaconTrace_BeaconTraceFeature.bundle/Contents/Resources/ja.lproj/Localizable.strings`,
  and confirmed `script/verify_localization_resources.sh` failed with the
  expected missing-resource error. Failure-path coverage is represented by
  `ScanStoreTests` cases named `Authorization denial prevents active scan from
  publishing`, `Authorization denial stops active auto scan`, and
  `Requires permission without requesting it at startup`.
- 2026-05-31 - XcodeBuildMCP macOS build used explicit flags rather than a
  defaults profile:
  `xcodebuildmcp macos build --project-path BeaconTrace.xcodeproj --scheme BeaconTrace --configuration Debug --derived-data-path .xcode-derived/MCPBuild --extra-args ARCHS=arm64`.
  The build succeeded with zero warnings and zero errors. Build settings
  recorded `PRODUCT_BUNDLE_IDENTIFIER=com.takuan-osho.BeaconTrace`,
  `MACOSX_DEPLOYMENT_TARGET=15.0`, `ASSETCATALOG_COMPILER_APPICON_NAME=AppIcon`,
  `CODE_SIGN_ENTITLEMENTS=Config/BeaconTrace.entitlements`,
  `ENABLE_APP_SANDBOX=YES`, `ENABLE_RESOURCE_ACCESS_LOCATION=YES`,
  `ENABLE_HARDENED_RUNTIME=NO`, and `SWIFT_OPTIMIZATION_LEVEL=-Onone` for
  Debug. Release build settings record `CODE_SIGN_IDENTITY=Developer ID
  Application`, `CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO`, and
  `ENABLE_HARDENED_RUNTIME=YES`; Release distribution still requires the
  maintainer's signing identity/team and notarization workflow.
- 2026-05-31 - App-product oracle passed for
  `.xcode-derived/MCPBuild/Build/Products/Debug/BeaconTrace.app`: bundle ID
  `com.takuan-osho.BeaconTrace`, executable `BeaconTrace`, app name
  `BeaconTrace`, minimum macOS `15.0`, Location usage strings present,
  `AppIcon.icns` and `Assets.car` present, `codesign --verify --deep --strict
  --verbose=2` passed, and entitlements included app sandbox,
  user-selected read-write files, Location, and `get-task-allow` for Debug.
- 2026-05-31 - `script/verify_localization_resources.sh` is now
  path-parameterized and passed against both the Xcode-built app and
  `dist/BeaconTrace.app`. It checks required files plus non-empty required
  keys for app `InfoPlist.strings` and feature `Localizable.strings`. Negative
  checks that removed `ja.lproj/Localizable.strings` and emptied the `scan`
  key in copied Xcode apps failed with the expected verifier errors.
- 2026-05-31 - Compatibility launch evidence: `script/build_and_run.sh
  --verify-fixture` and `script/build_and_run.sh --verify` both launched the
  SwiftPM-staged app successfully after updating the script for the
  `BeaconTrace_BeaconTraceFeature.bundle` resource bundle. The script remains
  supported for local smoke checks and fixture development, but is still
  launch-only/non-release because it does not perform the Xcode bundle signing
  and entitlement oracle.
- 2026-05-31 - Xcode-built fixture launch evidence:
  `xcodebuildmcp macos build-and-run --project-path BeaconTrace.xcodeproj --scheme BeaconTrace --configuration Debug --derived-data-path .xcode-derived/MCPRun --extra-args ARCHS=arm64 --launch-args --fixture-mode`
  succeeded. Computer Use confirmed the app window displayed fixture mode data:
  12 networks, Location authorized, auto scan on, channel footprint charts, and
  the network table. Xcode-built runtime failure-path evidence:
  `xcodebuildmcp macos build-and-run --project-path BeaconTrace.xcodeproj --scheme BeaconTrace --configuration Debug --derived-data-path .xcode-derived/MCPDenied --extra-args ARCHS=arm64 --launch-args --simulate-location-denied --output json`
  succeeded with bundle ID `com.takuan-osho.BeaconTrace` and no diagnostics.
  The SwiftPM-staged compatibility path also passed
  `script/build_and_run.sh --verify-location-denied`, and Computer Use
  previously confirmed that denied-location simulation can display
  `権限が必要` without changing the host Mac's real privacy settings.
- 2026-05-31 - Xcode preview evidence: `BeaconTraceApp/BeaconTracePreview.swift`
  contains the app-target-only `#Preview("Fixture Networks")` entry point, and
  `Sources/BeaconTraceFeature/Preview/BeaconTraceContentPreview.swift` provides
  the fixture-backed preview host without putting preview macros in SwiftPM
  package source. Xcode was opened on `BeaconTrace.xcodeproj`, active scheme was
  `BeaconTrace`, destination `My Mac`, and Computer Use confirmed the Preview
  Canvas rendered `Fixture Networks` with fixture scan data after Debug was
  made explicitly `-Onone`.
- 2026-05-31 - Second review found that the shared `BeaconTrace` scheme had no
  test action. Added a native `BeaconTraceTests` Xcode test bundle that points
  at the existing `Tests` folder and links the local `BeaconTraceCore` and
  `BeaconTraceFeature` SwiftPM products. `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test -project BeaconTrace.xcodeproj -scheme BeaconTrace -destination 'platform=macOS,arch=arm64' -enumerate-tests`
  listed the Swift Testing suite, and the same command without
  `-enumerate-tests` passed. `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test`
  also passed 181 tests.
- 2026-05-31 - Third review found that the `BeaconTraceTests` Release
  configuration inherited `Debug.xcconfig`, which made direct Release test
  target settings look like ordinary Debug settings. Added
  `Config/TestRelease.xcconfig` and pointed only the test bundle's Release
  configuration at it. The setting is intentionally test-bundle-specific:
  optimized, locally signed, testability-enabled, and not a substitute for the
  app target's Developer ID Release signing/notarization path. Verified
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project BeaconTrace.xcodeproj -target BeaconTraceTests -configuration Release -showBuildSettings`
  reports `SWIFT_OPTIMIZATION_LEVEL=-O`, `ENABLE_TESTABILITY=YES`, local
  signing, no hardened runtime, and macOS 15.0. Direct
  `xcodebuild -target BeaconTraceTests -configuration Release build` is not a
  validation gate because the package products used by `@testable` tests are
  not built with testability in that invocation; the supported Xcode test gate
  remains the shared `BeaconTrace` scheme's Debug test action.

## External References

- N/A - Derived from local BeaconTrace inspection, XcodeBuildMCP help-first
  workflow, Apple Xcode Help, and local CodexBar comparison.
