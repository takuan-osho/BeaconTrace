# App Language Override

## Metadata

- **ID**: T-l5a4a
- **Type**: Task Design
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: macOS SwiftUI reviewer, localization reviewer, QA reviewer
- **Status**: Phase 1 In Progress
- **Date**: 2026-05-23

## Links

- **Analysis**: [AN-1n3l4](../../analysis/AN-1n3l4-app-language-override-analysis.md)
- **Requirements**: [FR-9pug6](../../requirements/FR-9pug6-app-language-override.md)
- **Related ADRs**: [ADR-8jmii](../../adr/ADR-8jmii-app-language-override-policy.md), [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-l5a4a plan](plan.md)
- **Superseded Policy**: [T-g8yte design](../T-g8yte-settings-i18n/design.md), [T-g8yte plan](../T-g8yte-settings-i18n/plan.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Objective

Implement an app-local language picker in BeaconTrace Settings so users can
choose System Default, English, or Japanese for the app UI.

## Proposed Design

Add an app-defined language selection type in the app target. The type should
be small, closed, and repairable:

- `system`
- `english`
- `japanese`

The exact type name can follow implementation style, but it should expose:

- A persisted raw value.
- A display label resource.
- An optional locale identifier for non-system choices.
- A repair path that maps unknown raw values to System Default.

`SettingsStore` owns the selected language as nonsensitive preference state,
matching the existing default Auto Scan, scan interval, band sync, and Privacy
Mode settings. The store registers System Default, persists changes, and
repairs invalid stored values during initialization.

`BeaconTraceApp` applies the selected locale to both the main `WindowGroup` and
the `Settings` scene. The root should observe `SettingsStore` so changing the
picker recomputes the view tree without a new scan.

The Settings General tab replaces the explanatory-only Language section with a
native macOS picker. The picker should be compact and predictable in the
Settings form. Use localized labels for the section, picker, and explanatory
text. System Default should explain that BeaconTrace follows macOS. English and
Japanese should explain that only BeaconTrace's app UI is overridden.

The localization helper layer must be made language-aware. The implementation
must not assume `.environment(\.locale, ...)` updates strings already converted
to `String` through `L10n.string`. During Phase 1, compile-verify the exact
Swift/Foundation API to use. The chosen implementation must either add
locale-aware resource factory functions for `L10n` paths or add a focused
selected-localization lookup helper for the generated `Localizable.strings`
files. A fallback helper must resolve a specific selected localization; a plain
bundle lookup that follows the process language is not sufficient.

Scan failure display must be made render-time localizable. Current failed-state
behavior should not keep only localized text if that text can remain visible
after the user changes the app language. Store an error identity, resource key,
or small presentation value that can be resolved through the selected app
language at render time.

All UI-visible FormatStyle output produced outside SwiftUI `Text` must receive
the selected app locale. This includes scan intervals, last-scan display, and
other formatted values already computed as `String` before rendering.

CSV export headers remain English. This task is about app UI language, not data
export schema localization.

## UI Design

Settings -> General -> Language should contain:

- A picker labeled Language.
- Choices for System Default, English, and Japanese.
- Short explanatory copy under the picker.
- A localized accessible name and selected value.
- Keyboard operation through normal macOS focus and selection behavior.
- Non-hover help or description for what System Default and explicit overrides
  mean.

The picker must use a standard macOS Settings control. A `Picker` with an
appropriate style is preferred over custom buttons because the value is a
single exclusive preference.

The language change must not interrupt scanning, clear filters, change Privacy
Mode, or reset chart selections. Only user-facing language should change.

## Localization Design

Add manual keys to `Localizable.xcstrings` and generated `Localizable.strings`
for:

- System Default option label.
- English option label.
- Japanese option label.
- Language picker description.
- Override-specific help text.

Update `LocalizedStringResource+BeaconTrace.swift` with static resources or
helper functions matching the existing style.

Tests must cover representative values from each of these paths:

- Direct SwiftUI resource path, such as `Text(.general)`.
- Simple `L10n.string` bridge path.
- Interpolated `L10n` string path.
- Security or accessibility detail text.
- Privacy Mode help text.
- Numeric or date/time FormatStyle output visible in app UI.

Verification must distinguish BeaconTrace-owned prose from invariant technical
tokens and user/network-provided data. Terms such as `BSSID`, `RSSI`, `dBm`,
`macOS`, `CoreWLAN`, `WPA3`, cipher names, raw selector text, fixture SSIDs,
and scanned network identifiers may remain unchanged when they are domain data.

## Test Design

Unit tests:

1. `SettingsStore` default language is System Default.
2. English and Japanese selections persist across store reload.
3. Unknown stored values are repaired to System Default.
4. Invalid raw stored values are removed or rewritten and remain repaired after
   a second store reload.
5. Locale-specific string lookup returns English when English is selected.
6. Locale-specific string lookup returns Japanese when Japanese is selected.
7. Interpolated `L10n`, security/accessibility detail, Privacy Mode help, and
   visible formatted values use the selected language and locale.
8. Existing localization catalog parity tests still pass.
9. A deterministic failing scanner or fixture failure mode proves failed scan
   text re-renders in the selected app language without starting a new scan.

Integration or runtime checks:

1. Run fixture mode with an isolated defaults suite or reset language
   preference under a Japanese process-language baseline.
2. Select English from Settings using the picker.
3. Verify the main window and Settings window show English owned-string
   sentinels, then switch back to System Default and verify Japanese baseline
   behavior returns.
4. Run a second isolated fixture pass under an English process-language
   baseline.
5. Select Japanese from Settings using the picker.
6. Verify the main window and Settings window show Japanese owned-string
   sentinels, then switch back to System Default and verify English baseline
   behavior returns.
7. In both passes, inspect accessibility labels, values, hints,
   descriptions/help, and tooltips for the Settings picker, Privacy Mode,
   sidebar search state, one table row, one security detail surface, and one
   chart accessibility item.

## Validation Matrix

| Scenario | Expected behavior |
| --- | --- |
| Fresh defaults | System Default selected. |
| English selected on Japanese system | BeaconTrace UI is English. |
| Japanese selected on English system | BeaconTrace UI is Japanese. |
| System Default selected | BeaconTrace follows macOS/process language. |
| Relaunch after override | Stored override is restored. |
| Corrupt stored value | Store repairs to System Default. |
| Existing failed scan before switching | Failure text re-renders in the selected app language. |
| Formatted interval or date before switching | Formatted value uses the selected app locale after switching. |
| Privacy Mode enabled while switching language | Privacy state remains unchanged and text updates. |
| Active scan while switching language | Scan state remains unchanged and labels update. |
| Language picker keyboard use | Picker is reachable, announces its value, and keeps focus predictable. |
| Tooltip/help after switching | Help text uses the selected language or documented invariant tokens. |
| CSV export after switching language | Existing English header policy remains unchanged. |

The failed-scan scenario must be deterministic. Use an injected failing scanner
or fixture failure mode rather than depending on ambient Wi-Fi, permission, or
hardware failure. The verification must show that the same failed state changes
language from its stored identity/resource key without starting a replacement
scan.

## Runtime Owned-String Coverage

Implementation validation must cover at least these BeaconTrace-owned surfaces
in English and Japanese:

| Surface | Required evidence |
| --- | --- |
| Settings language picker | Label, selected value, option names, description/help, keyboard operation. |
| Toolbar/status | Scan state or interval text and Privacy Mode text. |
| Sidebar | Filter labels, search disabled or placeholder text, and empty state. |
| Table | Column label and one row value or accessibility summary. |
| Security detail | Display label, badge/warning/detail, and accessibility text. |
| Charts | Title/axis/legend or accessibility item. |
| Help/tooltips | Existing `.help(...)` surfaces plus new picker help. |
| Failed scan state | Existing failure text updates without a new scan. |

## Review Design

Before implementation begins, run adversarial documentation review from these
perspectives and fix the docs until there are no actionable findings:

- TDL/documentation reviewer: chain completeness, statuses, links, and
  supersession traceability.
- macOS SwiftUI reviewer: feasibility of locale override, `SettingsStore`,
  `L10n`, FormatStyle, and failed-state behavior.
- QA reviewer: acceptance criteria, fixture protocol, and test oracle.
- Accessibility reviewer: VoiceOver, help, tooltip, keyboard, and focus
  coverage.

After implementation reaches a working state, repeat review from these
perspectives:

- macOS SwiftUI reviewer: Settings control choice, app-state ownership, and
  immediate update behavior.
- Localization reviewer: no mixed-language UI, resource parity, Japanese
  wording, and bridge handling.
- QA reviewer: persistence, repair, fixture verification, and regression scope.

Accepted findings should be fixed and reviewed again before closure.

## Commit Traceability

Implementation commits for this task should reference:

- `Implements: FR-9pug6`
- `Related ADR: ADR-8jmii`
- `Task: T-l5a4a`

## External References

- Apple Developer Documentation: SwiftUI `EnvironmentValues.locale`
