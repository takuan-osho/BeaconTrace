# Xcode App Shell And SwiftPM Migration

## Metadata

- **ID**: T-r2b7x
- **Type**: Task Design
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: macOS architecture reviewer, build/release reviewer, TDL reviewer, QA reviewer
- **Status**: Completed
- **Date**: 2026-05-29

## Links

- **Analysis**: [AN-x2p7k](../../analysis/AN-x2p7k-xcode-shell-swiftpm-migration-analysis.md)
- **Requirements**: [FR-m6v9d](../../requirements/FR-m6v9d-xcode-app-shell-swiftpm-modules.md), [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-q4h8s](../../adr/ADR-q4h8s-xcode-app-shell-swiftpm-modules.md), [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-r2b7x plan](plan.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Implementation is local on `dev/implement-xcode-swiftpm-integration`

## Objective

Migrate BeaconTrace from SwiftPM-only app staging to an Xcode app shell plus
SwiftPM modules, preserving current behavior and tests while making Xcode the
natural surface for app icons, signing, capabilities, schemes, debugging, and
future archives.

## Proposed Design

### Target Shape

```text
BeaconTrace.xcodeproj
  BeaconTrace.app
    @main app shell
    Assets.xcassets
    Info.plist settings or generated Info.plist build settings
    entitlements
    shared BeaconTrace scheme
    local SwiftPM package product links

Package.swift
  BeaconTraceCore
  BeaconTraceFeature or equivalent app-feature library
  BeaconTraceTests

script/build_and_run.sh
  preserved during migration
```

The Xcode app shell should be intentionally thin. It should create the app
scene, provide app-bundle resources, own product identity, and import feature
modules. It should not become the home for parser logic, scanner protocols,
channel math, settings persistence, localization formatting, or export logic
unless a later implementation spike proves a specific piece must be app-target
only.

### Source Ownership

`BeaconTraceCore` remains the foundation for:

- Wi-Fi value models.
- Security and Information Element parsing.
- Channel/frequency modeling.
- Ordering/filtering support.
- Scanner protocols.
- Scheduler behavior.

App feature code should be separated from the app shell enough that tests do
not need to import the Xcode app target. The expected path is to introduce a
library target such as `BeaconTraceFeature` or an equivalent app module that
contains views, stores, services, localization helpers, fixture scanner, and
export services as appropriate. The app target then imports that module and
declares only the app entry point and app-bundle configuration.

The Phase 3 target contract is:

- Create a SwiftPM library product for testable app feature code.
- Move current test imports away from the SwiftPM executable target.
- Leave the SwiftPM executable as a thin compatibility `@main` wrapper.
- Keep the Xcode app shell as a separate thin `@main` wrapper.

If a feature file must remain app-target only, the task implementation must
explain why in the validation log.

### Resource Ownership

The migration must choose and document a single resource model.

Preferred direction:

- App product resources:
  - `Assets.xcassets`.
  - AppIcon.
  - App-level `Info.plist` keys.
  - Entitlements.
  - Signing/capability settings.
  - These belong to Xcode.
  - They must live outside SwiftPM executable target source paths, or
    `Package.swift` must explicitly exclude them and `swift test` must be
    warning-free for unhandled app assets.
- Feature/test resources:
  - `Localizable.xcstrings`.
  - Generated `Localizable.strings`.
  - Fixture resources, if any.
  - These may remain in a SwiftPM module if both SwiftPM tests and the Xcode
    app can resolve them consistently.

Any code that currently assumes `Bundle.module` must be audited. If the code
stays in a SwiftPM target, `Bundle.module` can remain valid. If the code moves
to the Xcode app target, the implementation must change it to an explicit app
or feature bundle lookup and add tests or runtime checks to prove the selected
resource is present.

### Entry Point Ownership

There must be exactly one `@main` app entry point for each app build path.

The implementation should avoid compiling the current SwiftPM executable
entry point directly into the Xcode app shell while also keeping the SwiftPM
executable active. Options:

1. Move current app scene construction into a feature module and create a small
   Xcode `@main` shell.
2. Keep the SwiftPM executable as compatibility during migration but exclude
   its `@main` file from the feature library.
3. Retire the SwiftPM executable only after the Xcode path and replacement
   local run script are verified.

The task must pick one option and record the tradeoff.

### Build And Tooling Design

The migration should use XcodeBuildMCP with help-first discovery and explicit
toolchain preflight:

1. `xcode-select -p`.
2. `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun --find xcodebuild`.
3. `xcodebuildmcp --help`.
4. `xcodebuildmcp tools`.
5. `xcodebuildmcp project-scaffolding scaffold-macos --help`.
6. Generate the scaffold only in `/private/tmp` or another temporary location.
7. Inspect generated project settings and adapt the necessary structure.
8. Use `xcodebuildmcp project-discovery discover-projects` after adding the
   project.
9. Before the first macOS build/run/test action, record whether the command uses
   explicit `--project-path`/`--workspace-path` and `--scheme` arguments or a
   configured XcodeBuildMCP defaults profile.
10. Use `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuildmcp macos list-schemes` and `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuildmcp macos build`
    once the project exists and session defaults/toolchain permissions allow it.

Discovery alone is not acceptance evidence. A placeholder
`BeaconTrace.xcodeproj` without `project.pbxproj` is invalid scratch state even
if discovery reports it. The first valid Xcode milestone requires a readable
project, shared `BeaconTrace` scheme, and successful Debug build.

Raw `xcodebuild` may be used to inspect or validate errors, but the final
developer-facing workflow should document the XcodeBuildMCP commands where
possible.

### Compatibility Design

`script/build_and_run.sh` remains supported during the migration. The task must
not remove it until the Xcode workflow is verified and a follow-up decision
chooses one of:

- Keep the script as a compatibility wrapper around Xcode build/run.
- Keep the script as a SwiftPM fixture/debug path only.
- Retire the script after updating README and Codex environment actions.

The README and `.codex/environments/environment.toml` should not be changed to
point at the new Xcode path until the Xcode path is verified.

During migration the script is launch-only/non-release unless it passes the same
signing, entitlement, and resource checks as the Xcode-built bundle. Known
differences must be recorded rather than silently accepted.

### App Bundle Oracles

| Property | Expected value or policy | Required command |
| --- | --- | --- |
| Bundle ID | `com.takuan-osho.BeaconTrace` unless a later requirement changes it | `/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' <App>/Contents/Info.plist` |
| Executable | `BeaconTrace` | `/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' <App>/Contents/Info.plist` |
| App name | `BeaconTrace` | `/usr/libexec/PlistBuddy -c 'Print :CFBundleName' <App>/Contents/Info.plist` |
| Minimum macOS | macOS 15 or newer | `/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' <App>/Contents/Info.plist` plus XcodeBuildMCP build settings |
| Usage strings | Location usage text present and localized as selected | `plutil -p <App>/Contents/Info.plist` and localization verifier |
| App icon | Xcode-owned AppIcon is referenced | XcodeBuildMCP build settings plus bundle inspection |
| Entitlements | Debug and Release files/settings explicit | `codesign -d --entitlements :- <App>` and XcodeBuildMCP build settings |
| Hardened runtime | Debug and Release policy recorded | XcodeBuildMCP build settings for `ENABLE_HARDENED_RUNTIME` |

## Validation Matrix

| Surface | Required evidence |
| --- | --- |
| Project discovery | XcodeBuildMCP finds the intended project/workspace, and `BeaconTrace.xcodeproj/project.pbxproj` or equivalent workspace-backed project is readable. |
| Schemes | `BeaconTrace` shared scheme is listed through XcodeBuildMCP macOS scheme listing. |
| Xcode build | Debug app target builds. |
| App bundle metadata | App bundle oracle table values match by `PlistBuddy`, `plutil`, and XcodeBuildMCP build settings. |
| Entitlements | Debug and Release entitlements are explicit; `codesign -d --entitlements :- <App>` output is recorded. |
| SwiftPM tests | `swift test` still passes without unhandled app-asset warnings. |
| Compatibility launch | Existing or updated script can still run normal launch smoke and deterministic fixture launch during migration. |
| Resources | A path-parameterized localization verifier passes against both the SwiftPM-staged bundle and the Xcode-built bundle; removing `en.lproj`, `ja.lproj`, or required localization files must fail in a negative check. |
| Runtime behavior | Normal launch smoke, deterministic fixture launch, and one documented failure-path check for denied/unavailable Location Services or no Wi-Fi interface are recorded. |
| Release boundary | Plan states what is and is not release-ready. |

### Rollback Gates

| Gate | Must pass before proceeding | Rollback state |
| --- | --- | --- |
| Before source moves | Current `swift test`, localization verifier for `dist/BeaconTrace.app`, and current script launch path are understood | Leave sources in current SwiftPM targets |
| After module split | `swift test` passes, tests import library products, and executable target is a thin wrapper | Revert the module split without adding Xcode project dependencies |
| After Xcode shell | Readable project, shared scheme, Debug build, app oracle checks, and resource verifier for Xcode bundle pass | Keep SwiftPM/script path as primary and mark Xcode project experimental |
| Before changing `.codex/environments/environment.toml` | Xcode path passes build, normal launch, fixture launch, resource, and entitlement checks | Keep Codex Run action on existing SwiftPM staging path |

## Review Design

Before implementation begins, run documentation review from these personas:

- TDL reviewer: verifies AN/FR/ADR/T links, status, traceability, and README
  index coverage.
- macOS architecture reviewer: checks whether the Xcode shell and SwiftPM
  module split is feasible and avoids duplicate source/resource ownership.
- build/release reviewer: checks XcodeBuildMCP usage, signing/capabilities,
  app bundle metadata, and release-boundary language.
- QA reviewer: checks acceptance criteria, validation commands, regression
  coverage, and rollback/compatibility plan.

Implementation should not start until these reviewers report no actionable
documentation findings or the findings are fixed and re-reviewed.

After implementation, repeat review from the same perspectives and include
actual command evidence.

## Commit Traceability

Implementation commits for this task should reference:

- `Implements: FR-m6v9d`
- `Related ADR: ADR-q4h8s`
- `Task: T-r2b7x`

## External References

- Apple Xcode Help: Build and run your app
- Apple Xcode Help: About the debug area
- Apple Xcode Help: Signing & Capabilities workflow
- Apple Xcode Help: About Archives organizer
- XcodeBuildMCP CLI help output
