# App Language Override Analysis

## Metadata

- **ID**: AN-1n3l4
- **Type**: Analysis
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: macOS SwiftUI reviewer, localization reviewer, QA reviewer
- **Status**: Complete
- **Date**: 2026-05-23

## Links

- **Analysis**: N/A - This document is the app language override analysis
- **Requirements**: [FR-9pug6](../requirements/FR-9pug6-app-language-override.md)
- **Related ADRs**: [ADR-8jmii](../adr/ADR-8jmii-app-language-override-policy.md), [ADR-ifyc8](../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-l5a4a](../tasks/T-l5a4a-app-language-override/design.md)
- **Superseded Policy**: [T-g8yte design](../tasks/T-g8yte-settings-i18n/design.md), [T-g8yte plan](../tasks/T-g8yte-settings-i18n/plan.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Purpose

BeaconTrace currently follows the language selected in macOS System Settings.
That policy was documented in `T-g8yte` as an OS-driven localization model with
no internal language picker. Actual use has shown a product need for switching
BeaconTrace's UI language from the app Settings window, especially when
preparing screenshots, demos, support material, and review artifacts without
changing the user's whole macOS language.

This analysis records why the original policy is no longer sufficient and how
to supersede it without losing the existing default behavior.

## Existing Baseline

The current implementation already has:

- A native macOS Settings scene with a General tab.
- A `SettingsStore` that persists nonsensitive preferences in `UserDefaults`.
- English and Japanese resources in `Localizable.xcstrings`, generated
  `Localizable.strings` files, and localized `InfoPlist.strings`.
- A hand-written `LocalizedStringResource` extension and `L10n` helper bridge.
- A Language section in Settings that only states the app follows macOS System
  Settings.

The relevant historical policy lives in
`docs/tasks/T-g8yte-settings-i18n/design.md`:

- Localization is OS-driven.
- The app does not provide an internal language picker.
- CSV headers remain English to avoid changing exported data shape.

The first two points conflict with the new requirement. The CSV export boundary
does not have to change for a UI-language override.

## Problem Statement

Users need BeaconTrace to display its app UI in a chosen supported language
without changing macOS language settings or relaunching the app with
`-AppleLanguages`. The app must keep the current system-following behavior as
the default, but Settings should allow an explicit override to a supported app
language.

This is not only a convenience issue. The app is used to create screenshots and
visual evidence. If every screenshot follows the user's personal macOS language,
the user has to leave BeaconTrace, change global system settings, restart the
app, or use launch arguments just to produce English UI output. That workflow
is too indirect for a first-class app setting.

## Conflict With Prior TDL

`T-g8yte` is a completed historical task for introducing Settings and i18n. Its
"no internal language picker" statement should remain as historical context for
that implementation slice, but new implementation work must follow this chain:

`AN-1n3l4` -> `FR-9pug6` -> `ADR-8jmii` -> `T-l5a4a`

This chain supersedes only the language-selection policy from `T-g8yte`. It
does not supersede the rest of the Settings architecture, resource staging,
Japanese localization, or CSV export compatibility decisions.

## Candidate Approaches

### Approach A: Keep OS-Driven Language Only

Keep the current text-only Settings section and require users to change macOS
System Settings or launch with language arguments.

Pros:

- No implementation risk.
- Matches Apple's default localization behavior.
- Keeps one source of locale truth.

Cons:

- Does not satisfy screenshot, support, demo, and review workflows.
- Makes English fixture verification less ergonomic on Japanese systems.
- Keeps a Settings section that explains behavior but gives no control.

Assessment: rejected for new work. It remains the default fallback behavior,
but not the whole product behavior.

### Approach B: App-Level Language Override In Settings

Persist an app preference with these choices:

- System Default
- English
- Japanese

The app applies the selected locale to the SwiftUI view tree and to any
existing string bridge that resolves localized text outside SwiftUI `Text`.

Pros:

- Keeps existing behavior as the default.
- Gives users an immediate, discoverable control in the existing Settings
  window.
- Does not mutate macOS language settings.
- Fits the existing `SettingsStore` pattern for nonsensitive preferences.
- Creates a deterministic fixture path for English and Japanese UI checks.

Cons:

- The current `L10n.string` bridge may not observe SwiftUI environment locale
  automatically, so implementation must verify and possibly refactor that path.
- FormatStyle usage outside `Text` may need explicit locale handling.
- Every language-sensitive UI path needs tests to avoid mixed-language output.

Assessment: recommended.

### Approach C: App Restart Or AppleLanguages Relaunch

Expose a language selection, persist it, and ask the user to restart the app so
the process launches with a language argument or altered process-level
language.

Pros:

- Easier to reason about bundle localization.
- Less risk of mixed-language view state.

Cons:

- Poor Settings experience for a small app.
- Still depends on process-level language mechanics.
- Makes screenshot preparation slower and harder to test interactively.

Assessment: reject for the first implementation unless compile-time validation
proves immediate switching cannot be made reliable.

### Approach D: Screenshot-Only Language Mode

Keep the app UI system-driven, but add a screenshot/export-only language
setting.

Pros:

- Narrowly targets the screenshot motivation.

Cons:

- Does not help demos, support calls, manual review, or normal in-app use.
- Creates two language models inside one app.
- Future PNG export is not the only place where visible text matters.

Assessment: reject. The product need is app UI language, not only image export.

## Recommended Policy

BeaconTrace should provide an app language override in Settings. The default is
System Default, preserving the current OS-driven behavior. Users may choose
English or Japanese to force BeaconTrace's UI into that language.

The override must apply to the main window, Settings window, visible strings,
accessibility strings, chart labels, table text, tooltips/help, empty states,
and formatted in-app values that are part of the UI. It should not change
macOS System Settings, should not write `AppleLanguages`, and should not alter
CSV export header compatibility unless a future requirement explicitly changes
export localization.

BeaconTrace-owned strings must switch as a coherent set, but the verification
oracle must not treat every English-looking token as a bug. Protocol tokens and
standard radio/security terms such as `BSSID`, `RSSI`, `dBm`, `macOS`,
`CoreWLAN`, `WPA3`, cipher names, raw selector text, and user- or
network-provided identifiers may remain untranslated when they are intentionally
domain-specific data rather than app-owned prose.

## Implementation Risks

1. `Text(.someKey)` can follow SwiftUI's locale environment, but
   `L10n.string(_:)` currently resolves a `String` outside a view environment.
   The implementation must compile-verify the exact locale injection path
   before relying on environment-only switching.
2. If some strings update through the environment and others use system locale,
   users can see mixed English/Japanese UI after switching.
3. `SettingsStore` must repair unknown stored language values to System Default
   so future language removals or corrupted defaults do not break launch.
4. Existing failed scan state currently stores localized text. If the app keeps
   a localized `String` in state, language changes cannot update an already
   visible failure without a new scan.
5. FormatStyle output produced outside SwiftUI `Text` may continue to use the
   process/system locale unless the selected app locale is applied explicitly.
6. Info.plist localization is process/bundle metadata and may not update like
   view content. This requirement is about app UI content, not Finder metadata.
7. Runtime verification needs both English and Japanese override checks because
   the previous app-level verification only checked Japanese through launch
   language settings.

## External References

- Apple Developer Documentation: SwiftUI `EnvironmentValues.locale`
