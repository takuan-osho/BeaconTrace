# Xcode App Shell With SwiftPM Modules

## Metadata

- **ID**: FR-m6v9d
- **Type**: Functional Requirement
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: macOS architecture reviewer, build/release reviewer, TDL reviewer, QA reviewer
- **Status**: Accepted
- **Date**: 2026-05-29

## Links

- **Analysis**: [AN-x2p7k](../analysis/AN-x2p7k-xcode-shell-swiftpm-migration-analysis.md)
- **Requirements**: [FR-5nsmh](FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-q4h8s](../adr/ADR-q4h8s-xcode-app-shell-swiftpm-modules.md), [ADR-ifyc8](../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-r2b7x](../tasks/T-r2b7x-xcode-app-shell-swiftpm-migration/design.md)
- **Issue**: N/A - No issue linked
- **PR**: [#14](https://github.com/takuan-osho/BeaconTrace/pull/14) - TDL documentation

## Context

BeaconTrace's foundational architecture requires a native macOS app that keeps
app bundle metadata, entitlements, signing, hardened runtime, notarization, and
release compatibility as first-class concerns. The current SwiftPM-only
implementation can build and stage a local `.app`, but it does not provide a
normal Xcode app target for app icon, Signing & Capabilities, schemes, Archive,
or XcodeBuildMCP macOS project workflows.

## Requirement

BeaconTrace must support an Xcode app project workflow while preserving SwiftPM
module and test workflows.

## Functional Behavior

1. The repository must include a checked-in Xcode project or workspace that can
   be opened as the primary macOS app development surface.
2. The Xcode app target must build a `BeaconTrace.app` product for macOS 15 or
   newer.
3. The Xcode app target must own app-product concerns:
   - AppIcon and asset catalog wiring.
   - Bundle identifier.
   - Marketing version and build number.
   - `Info.plist` keys required by BeaconTrace.
   - Entitlements.
   - Signing and capability settings.
   - Shared scheme for run, test, profile, analyze, and archive.
4. SwiftPM must remain the owner of reusable logic and deterministic tests.
5. The Xcode app target must consume BeaconTrace SwiftPM products as local
   package dependencies or through an equivalent workspace-local module
   arrangement, rather than duplicating reusable source ownership.
6. The migration must avoid compiling two active app entry points in the same
   app build graph.
7. The migration must preserve fixture mode, real CoreWLAN mode, Location
   Services usage text, localization behavior, CSV export, Privacy Mode, and
   current UI behavior unless a linked follow-up requirement explicitly changes
   them.
8. `script/build_and_run.sh` must remain available during migration until the
   Xcode workflow is validated and a follow-up decision either retires or
   redefines it.
9. The Xcode workflow must be discoverable by XcodeBuildMCP project discovery
   and usable by its macOS list-schemes and build workflows once local toolchain
   permissions are available.
10. The migration must document the single source of truth for bundle ID,
    app name, minimum macOS version, location usage strings, entitlements, and
    resource ownership.
11. The migration must not introduce third-party runtime dependencies or
    project-generation tools without a new ADR.
12. Release distribution must remain separated from local debug success. Future
    Developer ID signing, hardened runtime, notarization, stapling, and DMG
    packaging must be tracked as release-readiness work, not implied by adding
    `.xcodeproj`.

## Acceptance Criteria

1. Xcode project/workspace discovery reports exactly the intended BeaconTrace
   project/workspace, and the candidate is valid only when
   `BeaconTrace.xcodeproj/project.pbxproj` exists or an equivalent workspace
   points to a readable project.
2. Xcode lists a shared `BeaconTrace` app scheme through XcodeBuildMCP macOS
   scheme listing, not discovery alone.
3. A Debug build of the Xcode app target succeeds on the local Mac with Xcode.
4. The built Xcode app bundle matches the app-product oracle below.
5. The Xcode app target links the local SwiftPM module products and does not
   duplicate `BeaconTraceCore` source files directly.
6. Before the Xcode shell is treated as durable, app feature code that tests
   need must live in a SwiftPM library product such as `BeaconTraceFeature` or
   an explicitly named equivalent; tests must import library products rather
   than the SwiftPM executable target, and the executable target must become a
   thin compatibility `@main` wrapper.
7. `swift test` still succeeds for deterministic tests after the migration and
   does not emit unhandled-resource warnings from app-product assets.
8. The transition workflow records both a normal launch smoke check and a
   deterministic fixture launch check. `script/build_and_run.sh --verify` may
   satisfy only the normal launch smoke portion unless it is extended to verify
   fixture behavior. The script path is launch-only/non-release unless its
   signing and resource checks are made to match the Xcode bundle oracle.
9. Localization resources remain available through the selected resource
   ownership model in both SwiftPM tests and Xcode app builds.
10. No scan, parser, channel, export, privacy, or app-language tests regress.
11. The migration plan records any differences between the SwiftPM-staged app
    bundle and the Xcode-built app bundle.
12. XcodeBuildMCP validation commands and any sandbox/toolchain caveats are
    recorded in the task validation log.
13. The project documentation states whether `script/build_and_run.sh` is
    temporary compatibility, a supported alternate path, or superseded after
    the Xcode workflow is stable.

## App-Product Oracle

| Property | Expected value or policy | Required check |
| --- | --- | --- |
| Bundle identifier | `com.takuan-osho.BeaconTrace` unless a later requirement changes it | `/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' <App>/Contents/Info.plist` |
| Executable name | `BeaconTrace` | `/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' <App>/Contents/Info.plist` |
| Display/app name | `BeaconTrace` | `/usr/libexec/PlistBuddy -c 'Print :CFBundleName' <App>/Contents/Info.plist` and, if present, `CFBundleDisplayName` |
| Minimum macOS | macOS 15 or newer, matching `Package.swift` platform intent unless changed by requirement | `/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' <App>/Contents/Info.plist` and XcodeBuildMCP build settings |
| Location usage text | Present for macOS Location Services usage and localized where supported | `plutil -p <App>/Contents/Info.plist` plus localization verifier |
| App icon | Xcode-owned AppIcon asset referenced by app build settings or generated plist | XcodeBuildMCP build settings and built bundle inspection |
| Entitlements | Debug and Release entitlements are explicit; Release hardening/notarization remains future release work unless this task implements it | `codesign -d --entitlements :- <App>` and XcodeBuildMCP build settings for `CODE_SIGN_ENTITLEMENTS` |
| Hardened runtime | Debug value recorded; Release policy recorded without claiming notarization readiness | XcodeBuildMCP build settings for `ENABLE_HARDENED_RUNTIME` |
| Resources | `en.lproj`, `ja.lproj`, and `Localizable.xcstrings` or generated localized strings are present where the selected resource model requires them | A path-parameterized localization verifier must pass for the SwiftPM-staged bundle and the Xcode-built bundle |

## Non-Goals

- Do not implement notarization or DMG release packaging in this requirement.
- Do not remove SwiftPM tests.
- Do not rewrite BeaconTrace UI architecture.
- Do not add third-party project generators such as Tuist or XcodeGen without a
  separate ADR.
- Do not add UIKit or non-Apple UI frameworks.
- Do not change the app's runtime dependency policy.
- Do not change user-visible product behavior beyond build and packaging
  ownership.

## External References

- [AN-x2p7k Xcode App Shell And SwiftPM Migration Analysis](../analysis/AN-x2p7k-xcode-shell-swiftpm-migration-analysis.md)
- Apple Xcode Help: Signing & Capabilities workflow
- Apple Xcode Help: Build and run your app
- Apple Xcode Help: Create a Swift package
