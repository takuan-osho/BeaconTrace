# Settings and i18n Plan

## Metadata

- **ID**: T-g8yte
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: macOS SwiftUI reviewer, localization reviewer, QA reviewer, privacy reviewer
- **Status**: In Progress
- **Date**: 2026-05-17

## Links

- **Analysis**: N/A - Direct follow-up to existing architecture and analysis surface work
- **Requirements**: [FR-5nsmh](../../requirements/FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-g8yte design](design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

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
6. In Progress - Commit the localization/resource slice with the `gcm` skill.

### Phase 3: Multi-Persona Review Loop

Status: Pending.

1. Dispatch subagents for macOS SwiftUI, localization, QA, and privacy review.
2. Fix accepted blocking or high-value findings without widening scope.
3. Re-run affected tests and reviewer checks.
4. Repeat review/fix cycles until reviewers find no blocking correctness, UX,
   localization, privacy, or test gaps.
5. Commit review fixes with the `gcm` skill when they form a coherent slice.

### Phase 4: App Behavior Verification and Closure

Status: Pending.

1. Run `swift_package_build` and `swift_package_test` through XcodeBuildMCP.
2. Run `./script/build_and_run.sh --verify-fixture`.
3. Use Computer Use to inspect the running fixture app:
   - Settings window opens and shows General and Analysis tabs.
   - Auto Scan default and interval controls render correctly.
   - Band sync follows a specific sidebar Band filter and preserves manual chart
     band selection when the sidebar filter is All.
   - Japanese localization renders when launched with Japanese language settings.
4. Update this plan's validation log and status.
5. Stop only after tests, app verification, and review loop closure are complete.

## Acceptance Criteria

- `SettingsStore` persists nonsensitive settings and does not persist SSID,
  BSSID, scan snapshots, search text, or scan history.
- Auto Scan default affects launch behavior; the toolbar toggle remains runtime
  control.
- Channel Occupancy sync is on by default and follows the sidebar filter only
  when the filter is a specific band.
- Settings UI uses a native macOS Settings scene with room for future sections.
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

## External References

- N/A - Derived from local requirements, ADR, and active implementation plan.
