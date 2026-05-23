# Settings and i18n

## Metadata

- **ID**: T-g8yte
- **Type**: Task Design
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: macOS SwiftUI reviewer, localization reviewer, QA reviewer, privacy reviewer
- **Status**: Completed
- **Date**: 2026-05-17

## Links

- **Analysis**: N/A - Direct follow-up to existing architecture and analysis surface work
- **Requirements**: [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md), [ADR-8jmii](../../adr/ADR-8jmii-app-language-override-policy.md)
- **Superseding language policy**: [FR-9pug6](../../requirements/FR-9pug6-app-language-override.md), [T-l5a4a](../T-l5a4a-app-language-override/design.md)
- **Tasks**: [T-g8yte plan](plan.md)
- **Issue**: N/A - No issue linked
- **PR**: [#3](https://github.com/takuan-osho/BeaconTrace/pull/3)

## Objective

Add a native macOS Settings window that can grow without becoming a single
monolithic view, persist nonsensitive user preferences, and introduce
OS-driven localization with Japanese as the first additional language.

## Proposed Design

BeaconTrace will own durable preferences in a `@MainActor @Observable`
`SettingsStore`. The app creates one store at launch and injects it into
`ScanStore`, the main content view, and the Settings scene. `ScanStore` uses
the store only for scan defaults and interval timing; runtime scan state remains
owned by `ScanStore`.

The Settings scene uses a tabbed macOS layout:

- General: default Auto Scan behavior, scan interval, and language behavior.
- Analysis: whether Channel Occupancy follows the sidebar Band filter.

Channel Occupancy band synchronization is implemented as a small deterministic
policy. When synchronization is enabled and the sidebar Band filter is a
specific band, the chart displays that band and disables manual chart band
buttons. When the sidebar filter is All, the chart preserves the user's manual
chart band selection. When synchronization is disabled, the chart remains
independent of the sidebar filter.

Localization is OS-driven. The app does not provide an internal language
picker. User-facing SwiftUI strings are backed by `Localizable.xcstrings` in
the executable target resources, with English as the source language and
Japanese translations. CSV headers remain English in this task to avoid
changing exported data shape.

## Supersession Note

As of 2026-05-23, the OS-driven-only language policy above is superseded by
[ADR-8jmii](../../adr/ADR-8jmii-app-language-override-policy.md) and
[FR-9pug6](../../requirements/FR-9pug6-app-language-override.md). New language
selection work must prioritize an app Settings picker with System Default,
English, and Japanese. The historical `T-g8yte` implementation remains the
source for the native Settings structure, `SettingsStore`, bundled English and
Japanese resources, SwiftPM resource staging, and English CSV header policy.

The SwiftPM app-bundle script must copy resource bundles and localized
`InfoPlist.strings` into `dist/BeaconTrace.app` so fixture verification tests
the same resource path users will run locally.

## Sidebar Filter Label Polish

The sidebar filter sections use visible section headers for their group names.
Inline Picker labels for Band and Security should not also render visibly inside
the row because that duplicates the section header and consumes narrow sidebar
width. The Picker labels remain in the SwiftUI hierarchy for semantics and
accessibility, but the visible row content starts at the radio button choices.

This keeps the visual hierarchy:

- Section header: the group name, such as Band or Security.
- Radio options: the selectable values, such as All, 2.4 GHz, or WPA2-Personal.

No filtering behavior, localization keys, or persisted settings change as part
of this polish.

## Test Design

Unit tests cover settings persistence with isolated `UserDefaults` suites and
the band synchronization policy's three important states: specific sidebar band,
All sidebar filter, and synchronization disabled.

Implementation validation uses XcodeBuildMCP for SwiftPM build/test, then the
existing bundle script for app resource staging. Final visual validation uses
fixture mode and Computer Use to inspect Settings, band synchronization, and
Japanese localization behavior in the running app.

Sidebar polish validation uses the fixture app and Computer Use at a narrow
sidebar width. The expected result is that Band and Security appear once as
section headers and the radio option text does not overflow because of a
duplicated row label.

## Review Design

After implementation reaches a working state, run multiple subagent reviews:

- macOS SwiftUI reviewer: Settings structure, state ownership, HIG fit.
- Localization reviewer: string coverage, Japanese wording, resource staging.
- QA reviewer: deterministic tests and fixture validation coverage.
- Privacy reviewer: no persistence of sensitive scan data and no export shape
  regression.

Accepted findings are fixed and reviewed again until no reviewer identifies a
blocking correctness, UX, localization, privacy, or test gap.

## Commit Traceability

Implementation commits for this task should reference:

- `Implements: FR-5nsmh`
- `Related ADR: ADR-ifyc8`
- `Task: T-g8yte`

## External References

- Apple Human Interface Guidelines: Settings and preferences conventions
- XcodeBuildMCP Swift Package workflow available in this checkout
