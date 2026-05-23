# Settings and i18n Plan

## Metadata

- **ID**: T-g8yte
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: macOS SwiftUI reviewer, localization reviewer, QA reviewer, privacy reviewer
- **Status**: Completed
- **Date**: 2026-05-17

## Links

- **Analysis**: N/A - Direct follow-up to existing architecture and analysis surface work
- **Requirements**: [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md), [ADR-8jmii](../../adr/ADR-8jmii-app-language-override-policy.md)
- **Superseding language policy**: [FR-9pug6](../../requirements/FR-9pug6-app-language-override.md), [T-l5a4a](../T-l5a4a-app-language-override/design.md)
- **Tasks**: [T-g8yte design](design.md)
- **Issue**: N/A - No issue linked
- **PR**: [#3](https://github.com/takuan-osho/BeaconTrace/pull/3)

## Phases

### Phase 1: Traceable Planning and First Settings Slice

Status: Completed.

1. Completed - Create this TDL task design and plan before continuing feature work.
2. Completed - Add `SettingsStore`, app injection, Auto Scan default behavior,
   scan interval persistence, and Channel Occupancy band synchronization.
3. Completed - Add unit tests for settings persistence and band synchronization.
4. Completed - Run XcodeBuildMCP SwiftPM tests.
5. Completed - Commit the cohesive first settings slice with the `gcm` skill.

### Phase 2: Localization and Bundle Resources

Status: Completed.

1. Completed - Add `Localizable.xcstrings` with English source strings and Japanese translations.
2. Completed - Move visible SwiftUI and accessibility strings to localized resources.
3. Completed - Keep CSV headers English for export compatibility.
4. Completed - Update `Package.swift` and `script/build_and_run.sh` so SwiftPM resources and
   `InfoPlist.strings` are staged in `dist/BeaconTrace.app`.
5. Completed - Run XcodeBuildMCP build/test and fixture bundle verification.
6. Completed - Commit the localization/resource slice with the `gcm` skill.

### Phase 3: Multi-Persona Review Loop

Status: Completed.

1. Completed - Dispatch subagents for macOS SwiftUI, localization, QA, and privacy review.
2. Completed - Fix accepted blocking or high-value findings without widening scope.
3. Completed - Re-run affected tests and reviewer checks.
4. Completed - Repeat review/fix cycles until reviewers find no blocking correctness, UX,
   localization, privacy, or test gaps.
5. Completed - Commit review fixes with the `gcm` skill when they form a coherent slice.

### Phase 4: App Behavior Verification and Closure

Status: Completed.

1. Completed - Run `swift_package_build` and `swift_package_test` through XcodeBuildMCP.
2. Completed - Run `./script/build_and_run.sh --verify-fixture`.
3. Completed - Use Computer Use to inspect the running fixture app:
   - Settings window opens and shows General and Analysis tabs.
   - Auto Scan default and interval controls render correctly.
   - Band sync follows a specific sidebar Band filter and preserves manual chart
     band selection when the sidebar filter is All.
   - Japanese localization renders when launched with Japanese language settings.
4. Completed - Update this plan's validation log and status.
5. Completed - Stop only after tests, app verification, and review loop closure are complete.

### Phase 5: Sidebar Filter Label Polish

Status: Completed.

1. Completed - Document the sidebar filter label issue and visual design before
   continuing code changes.
2. Completed - Hide visible inline Picker labels for Band and Security while
   preserving the Picker labels for SwiftUI semantics and accessibility.
3. Completed - Run XcodeBuildMCP SwiftPM build/test.
4. Completed - Run `./script/build_and_run.sh --verify-fixture`.
5. Completed - Use Computer Use to verify the narrow sidebar shows each filter
   group label only once and keeps radio option text readable.
6. Completed - Commit the sidebar polish slice with the `gcm` skill.

## Acceptance Criteria

- `SettingsStore` persists nonsensitive settings and does not persist SSID,
  BSSID, scan snapshots, search text, or scan history.
- Auto Scan default affects launch behavior; the toolbar toggle remains runtime
  control.
- Channel Occupancy sync is on by default and follows the sidebar filter only
  when the filter is a specific band.
- Settings UI uses a native macOS Settings scene with room for future sections.
- Sidebar filter sections show Band and Security as section headers only; radio
  rows do not duplicate those labels or truncate option text because of them.
- User-facing SwiftUI strings are localizable, with Japanese translations added.
- XcodeBuildMCP SwiftPM build/test succeeds.
- Fixture bundle verification succeeds.
- Computer Use verification confirms Settings and localization behavior.

## Validation Log

- 2026-05-17 - Confirmed XcodeBuildMCP `swift_package_test` works in this
  checkout after setting `DEVELOPER_DIR` to Xcode.app.
- 2026-05-17 - Created TDL task T-g8yte before continuing implementation.
- 2026-05-17 - Added and committed the first settings slice with XcodeBuildMCP
  SwiftPM tests passing.
- 2026-05-17 - Added localization resources and verified XcodeBuildMCP
  SwiftPM tests plus `./script/build_and_run.sh --verify-fixture`.
- 2026-05-17 - Completed multi-persona review loop. Accepted findings fixed
  SettingsStore interval repair persistence, startup Auto Scan permission behavior,
  Channel Occupancy band-filter independence, sanitized scan failure display, and
  runtime Japanese string lookup.
- 2026-05-17 - Final XcodeBuildMCP `swift_package_build` and
  `swift_package_test` passed with no warnings or test failures.
- 2026-05-17 - Final `./script/build_and_run.sh --verify-fixture` passed with
  bundle-local `fixture-mode` marker verification.
- 2026-05-17 - Computer Use verified fixture-mode app behavior: Settings General
  and Analysis tabs render, Channel Occupancy follows sidebar 5 GHz when sync is
  on, sync off preserves manual chart selection, and Japanese UI renders with
  `-AppleLanguages '(ja)'`.
- 2026-05-17 - Committed review fixes with `gcm` as
  `84939ef fix: Address settings review findings`.
- 2026-05-17 - Added Phase 5 sidebar label polish plan before committing code.
  XcodeBuildMCP SwiftPM build/test passed, fixture verification passed, and
  Computer Use confirmed Band and Security render as section headers only in the
  narrow sidebar while radio options remain readable.
- 2026-05-17 - Updated task links after opening PR #3.
- 2026-05-17 - Set task status to Under Review while PR #3 is open.
- 2026-05-23 - Verified PR #3 is closed and merged, then updated this
  historical task status to Completed.
- 2026-05-23 - The OS-driven-only language policy from this task was
  superseded by `FR-9pug6`, `ADR-8jmii`, and `T-l5a4a`. Future language
  selection work should use an app Settings picker while preserving System
  Default as the default behavior.

## External References

- N/A - Derived from local requirements, ADR, and active implementation plan.
