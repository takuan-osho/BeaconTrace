# Xcode App Shell And SwiftPM Migration Analysis

## Metadata

- **ID**: AN-x2p7k
- **Type**: Analysis
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: macOS architecture reviewer, build/release reviewer, TDL reviewer, QA reviewer
- **Status**: Complete
- **Date**: 2026-05-29

## Links

- **Analysis**: N/A - This document is the Xcode app shell and SwiftPM migration analysis
- **Requirements**: [FR-m6v9d](../requirements/FR-m6v9d-xcode-app-shell-swiftpm-modules.md), [FR-5nsmh](../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-q4h8s](../adr/ADR-q4h8s-xcode-app-shell-swiftpm-modules.md), [ADR-ifyc8](../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-r2b7x](../tasks/T-r2b7x-xcode-app-shell-swiftpm-migration/design.md)
- **Issue**: N/A - No issue linked
- **PR**: [#14](https://github.com/takuan-osho/BeaconTrace/pull/14) - TDL documentation

## Purpose

BeaconTrace began as a SwiftPM-first macOS app. That has been useful for fast
agent-driven iteration, deterministic Swift Testing, and a simple
`script/build_and_run.sh` workflow. The project now needs Xcode-native app
configuration surfaces such as AppIcon, `Info.plist`, entitlements, signing,
capabilities, schemes, Archive, and future distribution checks. This analysis
records why the next migration should use an Xcode app shell while preserving
SwiftPM modules for reusable logic and tests.

## Pre-Migration Baseline

Before the implementation phase, the repository had:

- `Package.swift` with `BeaconTraceCore`, `BeaconTrace`, and
  `BeaconTraceTests`.
- `Sources/BeaconTraceCore` for value models, analysis, parsing, channel math,
  and scanning protocols.
- `Sources/BeaconTrace` for the SwiftUI app, stores, views, CoreWLAN service,
  Location Services service, CSV export, resources, and app entry point.
- `Sources/BeaconTrace/Resources` with `Localizable.xcstrings`,
  generated `Localizable.strings`, and localized `InfoPlist.strings`.
- `script/build_and_run.sh`, which builds with SwiftPM, stages
  `dist/BeaconTrace.app`, writes a generated `Info.plist`, copies resources,
  and launches the app bundle.
- No checked-in main app `.xcodeproj` or `.xcworkspace`.
- Any placeholder `BeaconTrace.xcodeproj` directory without
  `BeaconTrace.xcodeproj/project.pbxproj` is invalid scratch state, not a
  project migration milestone. XcodeBuildMCP discovery can count such a
  directory even though scheme listing and build workflows cannot use it.
- `.xcodebuildmcp/config.yaml` may exist locally, but XcodeBuildMCP project
  discovery only becomes useful for project build/run once a real project or
  workspace exists.

The app was therefore SwiftPM-valid, but not yet Xcode-project-shaped for normal
macOS app configuration. The implementation recorded in
`T-r2b7x` has since added a checked-in `BeaconTrace.xcodeproj`, moved testable
app code into `Sources/BeaconTraceFeature`, added `BeaconTraceApp` and
`Config`, and left `Sources/BeaconTrace` as a thin SwiftPM compatibility
executable wrapper.

## Problem Statement

BeaconTrace needs to move from "SwiftPM can produce a runnable app bundle
through a script" to "Xcode can open, configure, build, debug, archive, and
eventually distribute the app without contradicting the SwiftPM test/module
model."

The migration must not break the existing runtime behavior, tests, localization
resources, fixture mode, privacy posture, or zero-third-party-runtime-dependency
policy. It must also avoid creating two competing app packaging definitions
that drift silently.

## Scenario Comparison

| Scenario | Shape | Advantages | Risks | Assessment |
| --- | --- | --- | --- | --- |
| A: Keep SwiftPM-only | Keep `Package.swift` and `script/build_and_run.sh` as the only app build path. | Lowest immediate churn; keeps current tests and script workflow. | Xcode UI for icons, capabilities, signing, Archive, and project schemes remains weak. | Insufficient for the new goal. |
| B: Hand-write a minimal `.xcodeproj` around current sources | Add a project that directly builds existing `Sources/BeaconTrace` and links `BeaconTraceCore`. | Small file movement; quick path to Run in Xcode. | High risk of fragile `project.pbxproj`, resource duplication, `Bundle.module` mismatch, and local package resolution errors. | Useful only as a short spike, not the durable migration. |
| C: Run `xcodebuildmcp scaffold-macos` directly in the repo | Let the scaffold create a new app project structure in place. | Official tool shape; good Xcode defaults. | Scaffolding is new-project-oriented and can collide with existing layout, names, resources, docs, and tests. | Do not apply directly to the production tree. |
| D: Generate scaffold in temp and adapt it | Create a temporary XcodeBuildMCP macOS scaffold, inspect the generated project shape, then migrate BeaconTrace to an Xcode app shell plus local SwiftPM modules. | Keeps Xcode-native app configuration while preserving SwiftPM logic and test ownership; avoids direct scaffold collisions. | Requires planned target split and careful resource ownership. | Recommended. |
| E: Rebuild as Xcode-only | Move all sources into Xcode targets and make SwiftPM optional or remove it. | Most conventional single-Xcode-app experience. | Loses the current SwiftPM-first testing ergonomics and increases project-file churn. | Too disruptive for the current stage. |

## Recommended Scenario

Use Scenario D.

BeaconTrace should gain a thin Xcode app shell that owns product-level macOS
concerns:

- AppIcon and asset catalogs.
- Bundle identifier, version, build number, `Info.plist` keys.
- Entitlements, App Sandbox, Location Services entitlement, file export
  entitlement, signing, and capabilities.
- Schemes for run, test, profile, analyze, and archive.
- Archive/export readiness for future Developer ID and DMG distribution.

SwiftPM should continue to own reusable implementation and deterministic tests:

- `BeaconTraceCore` remains the pure logic module.
- App features should be moved into one or more library targets where useful,
  so the Xcode app shell imports them instead of duplicating source ownership.
- Tests should remain runnable with `swift test` for parser, channel,
  scheduler, store, localization, and export behavior.

The resulting shape is:

```text
BeaconTrace.xcodeproj
  BeaconTrace.app target
    App entry point
    Assets.xcassets
    Info.plist / generated Info.plist settings
    entitlements
    signing / capabilities
    local Swift package product links

Package.swift
  BeaconTraceCore
  BeaconTraceFeature or equivalent app-feature library
  BeaconTraceTests

script/
  build_and_run.sh initially preserved as compatibility path
```

## Why CodexBar Is Not The Same Model

CodexBar is a useful comparison, but it is not the best target shape for
BeaconTrace. The inspected CodexBar repository keeps its main app SwiftPM-first
and stages `CodexBar.app` through scripts. It uses a dedicated Xcode project
for its widget extension, while the main app's `Info.plist`, entitlements,
helpers, icon handling, Sparkle embedding, and signing are mostly script-owned.

That is a strong fit for a highly scripted menu bar app with CLI and release
automation. BeaconTrace's goal is different: make a normal macOS desktop app
easier to configure and debug through Xcode while keeping SwiftPM strengths.
For BeaconTrace, the main app shell itself should be Xcode-owned.

## Migration Risks

1. `Bundle.module` only exists for SwiftPM targets. Any code moved into an
   Xcode app target must not rely on `Bundle.module`, or resources must remain
   in a SwiftPM package target.
2. `@main` must have one owner. During migration, avoid having both the SwiftPM
   executable and the Xcode app shell compile the same app entry point in one
   build graph.
3. Resource ownership must be single-source. `Localizable.xcstrings`,
   generated strings, `InfoPlist.strings`, and future asset catalogs must not
   diverge between SwiftPM and Xcode paths.
4. `script/build_and_run.sh` and Xcode build settings can drift if both write
   separate `Info.plist` values, bundle IDs, or entitlements.
5. XcodeBuildMCP scaffolding should be treated as a reference template, not an
   in-place migration tool.
6. Developer ID signing, notarization, and DMG distribution require separate
   release validation. A successful local Xcode Debug build is not release
   readiness.
7. The migration may expose existing assumptions in tests that import the
   SwiftPM executable target directly.
8. Asset catalogs under SwiftPM executable target paths can create SwiftPM
   warnings or drift unless they are excluded intentionally. Xcode-owned app
   assets should live in the Xcode shell area after the app project exists.

## Decision Drivers

- Preserve existing app behavior and tests before changing packaging.
- Give Xcode ownership of app-product concerns that Xcode is designed to
  manage.
- Keep deterministic logic tests runnable without launching the app.
- Avoid third-party project generators unless a later ADR justifies them.
- Keep release automation honest by separating local debug build, archive,
  signing, notarization, and DMG verification.
- Make XcodeBuildMCP useful through real project/workspace discovery and
  macOS build/run/test workflows.

## External References

- Apple Xcode Help: Build and run your app
- Apple Xcode Help: About the debug area
- Apple Xcode Help: Signing & Capabilities workflow
- Apple Xcode Help: About Archives organizer
- Apple Xcode Help: Create a Swift package
- XcodeBuildMCP CLI help and project-scaffolding/macOS workflow help output
- Local CodexBar inspection in `/private/tmp/CodexBar-inspect`
