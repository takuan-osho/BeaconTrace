# Xcode App Shell And SwiftPM Migration Plan

## Metadata

- **ID**: T-r2b7x
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: macOS architecture reviewer, build/release reviewer, TDL reviewer, QA reviewer
- **Status**: In Progress
- **Date**: 2026-05-29

## Links

- **Analysis**: [AN-x2p7k](../../analysis/AN-x2p7k-xcode-shell-swiftpm-migration-analysis.md)
- **Requirements**: [FR-m6v9d](../../requirements/FR-m6v9d-xcode-app-shell-swiftpm-modules.md), [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-q4h8s](../../adr/ADR-q4h8s-xcode-app-shell-swiftpm-modules.md), [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-r2b7x design](design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Phases

### Phase 1: Documentation And Review Gate

Status: In Progress.

1. Completed - Create `AN-x2p7k`, `FR-m6v9d`, `ADR-q4h8s`, and `T-r2b7x`.
2. Completed - Update `docs/README.md` trace index.
3. In Progress - Run multi-persona documentation review with TDL, macOS
   architecture, build/release, and QA reviewers.
4. In Progress - Fix accepted findings and re-review until no actionable findings
   remain.

### Phase 2: Tooling Spike

Status: Not Started.

1. Pending - Record `xcode-select -p` and
   `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun --find xcodebuild`.
2. Pending - Record `xcodebuildmcp --help` and `xcodebuildmcp tools` output
   relevant to the migration.
3. Pending - Generate a temporary macOS scaffold outside the repository.
4. Pending - Inspect scaffolded project, scheme, config, entitlements, and
   asset catalog structure.
5. Pending - Decide the exact project/workspace file layout for BeaconTrace.
6. Pending - Record any XcodeBuildMCP, Xcode, DerivedData, or SwiftPM cache
   permission caveats.
7. Pending - Remove or explicitly label any placeholder `BeaconTrace.xcodeproj`
   that lacks `project.pbxproj`; do not count discovery of that placeholder as
   validation.
8. Pending - Record whether XcodeBuildMCP macOS build/run/test commands use
   explicit project/scheme flags or a configured defaults profile.

### Phase 3: Module Boundary Preparation

Status: Not Started.

1. Pending - Audit imports and source ownership for `Sources/BeaconTrace`.
2. Pending - Decide whether to introduce `BeaconTraceFeature` or a differently
   named app-feature SwiftPM library target.
3. Pending - Move testable app feature code into the chosen SwiftPM library
   target without changing behavior.
4. Pending - Switch tests that currently import the SwiftPM executable target to
   import library products instead.
5. Pending - Leave the SwiftPM executable target as a thin compatibility
   `@main` wrapper.
6. Pending - Keep one app entry point per build path.
7. Pending - Add or adjust tests if target import boundaries change.

### Phase 4: Xcode App Shell

Status: Not Started.

1. Pending - Add the Xcode project or workspace.
2. Pending - Add the `BeaconTrace.app` target.
3. Pending - Add app-product resources such as `Assets.xcassets` and AppIcon
   placeholders or final icon files.
4. Pending - Keep Xcode-owned asset catalogs outside SwiftPM target source
   paths, or explicitly exclude them from `Package.swift` with warning-free
   SwiftPM validation.
5. Pending - Add `Info.plist` settings or generated Info.plist build settings.
6. Pending - Add Debug and Release entitlements.
7. Pending - Link local SwiftPM package products.
8. Pending - Add and share the `BeaconTrace` scheme.
9. Pending - Configure XcodeBuildMCP session defaults if appropriate.

### Phase 5: Compatibility And Documentation

Status: Not Started.

1. Pending - Keep `script/build_and_run.sh` working or update it as a
   compatibility wrapper only after the Xcode path is validated.
2. Pending - Update README development instructions with both current and new
   validated paths.
3. Pending - Update `.codex/environments/environment.toml` only if the Run
   action should move from SwiftPM staging to Xcode build/run.
4. Pending - Document any temporary differences between SwiftPM-staged and
   Xcode-built app bundles.
5. Pending - Treat `script/build_and_run.sh` as launch-only/non-release unless
   it passes the same signing, entitlement, and resource checks as the Xcode
   bundle.

### Phase 6: Verification And Closure

Status: Not Started.

1. Pending - Run SwiftPM tests with the Xcode toolchain.
2. Pending - Run path-parameterized localization resource verification against
   the SwiftPM-staged app and Xcode-built app; include a negative check for
   missing `en.lproj`, `ja.lproj`, or required localization files.
3. Pending - Run XcodeBuildMCP project discovery and reject unreadable
   placeholder projects.
4. Pending - Run XcodeBuildMCP scheme listing.
5. Pending - Build the Xcode app target.
6. Pending - Inspect built bundle metadata and entitlements with `PlistBuddy`,
   `plutil`, XcodeBuildMCP build settings, `codesign --verify --deep --strict
   --verbose=2 <App>`, and `codesign -d --entitlements :- <App>`.
7. Pending - Run normal launch smoke from the verified workflow.
8. Pending - Launch fixture mode from the verified workflow.
9. Pending - Record one failure-path check for denied/unavailable Location
   Services or no Wi-Fi interface.
10. Pending - Run review from TDL, macOS architecture, build/release, and QA
   perspectives.
11. Pending - Fix accepted findings and re-run affected checks.
12. Pending - Update this plan's validation log and status.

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
| App icon | Xcode-owned AppIcon referenced | XcodeBuildMCP build settings and bundle inspection |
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
- Release readiness is not overstated.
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
  SwiftPM test paths still report the current baseline warning for unhandled
  `Sources/BeaconTrace/Assets.xcassets`, which is why this plan requires
  Xcode-owned asset catalogs to move outside SwiftPM target paths or be
  explicitly excluded with warning-free validation before the Xcode shell is
  accepted.

## External References

- N/A - Derived from local BeaconTrace inspection, XcodeBuildMCP help-first
  workflow, Apple Xcode Help, and local CodexBar comparison.
