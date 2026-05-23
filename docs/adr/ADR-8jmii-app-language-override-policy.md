# App Language Override Policy

## Metadata

- **ID**: ADR-8jmii
- **Type**: Architecture Decision Record
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: macOS SwiftUI reviewer, localization reviewer, QA reviewer
- **Status**: Accepted
- **Date**: 2026-05-23

## Links

- **Analysis**: [AN-1n3l4](../analysis/AN-1n3l4-app-language-override-analysis.md)
- **Requirements**: [FR-9pug6](../requirements/FR-9pug6-app-language-override.md)
- **Related ADRs**: [ADR-ifyc8](ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-l5a4a](../tasks/T-l5a4a-app-language-override/design.md)
- **Superseded Policy**: [T-g8yte design](../tasks/T-g8yte-settings-i18n/design.md), [T-g8yte plan](../tasks/T-g8yte-settings-i18n/plan.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

BeaconTrace's first Settings and i18n task intentionally chose OS-driven
localization and explicitly said the app would not provide an internal language
picker. That was a reasonable initial policy because it matched platform
defaults and avoided locale-state complexity.

The product need has changed. BeaconTrace users need app-local language control
for screenshots, demos, support, and review workflows. The app already has a
native Settings window, app-local `SettingsStore`, and bundled English and
Japanese resources, so language choice can fit into existing architecture.

SwiftUI exposes `EnvironmentValues.locale` as "the current locale that views
should use." That environment value is suitable for view-tree localization, but
BeaconTrace also has `L10n.string` helpers that resolve strings outside direct
SwiftUI `Text` rendering. The implementation therefore needs a language policy
that covers both SwiftUI environment localization and string-bridge lookup.

## Decision

BeaconTrace will supersede the OS-driven-only language policy with an
app-language override policy.

The app will persist an `AppLanguage` preference in `SettingsStore` with these
choices:

- System Default
- English
- Japanese

System Default remains the default and means BeaconTrace follows macOS language
selection. English and Japanese force BeaconTrace app UI resources to the
selected locale. The app will apply the selected locale at the root SwiftUI view
tree and through the localization bridge used by non-`Text` string generation.

The app will not modify macOS System Settings, will not write `AppleLanguages`
at runtime, and will not require a relaunch for normal view content. CSV export
headers remain controlled by the existing export compatibility policy.

## Superseded Policy

This ADR supersedes only the following sentence-level policy from
`T-g8yte-settings-i18n`:

- "Localization is OS-driven. The app does not provide an internal language
  picker."

All other `T-g8yte` decisions remain in effect unless separately superseded:

- Native macOS Settings scene.
- `@MainActor @Observable` `SettingsStore`.
- Bundled English and Japanese localization resources.
- SwiftPM resource staging.
- English CSV headers for export compatibility.

## Rationale

An app-local override preserves platform default behavior while removing the
need to change global macOS language settings for a single app. It also gives
BeaconTrace a deterministic way to verify English and Japanese UI in fixture
mode.

Keeping System Default as the default avoids surprising existing users. Adding
only English and Japanese matches the currently supported resource set and
prevents partially translated language choices.

Persisting the preference in `SettingsStore` follows existing nonsensitive
preference ownership. The selected language is not scan data and does not
create the privacy risks associated with SSID, BSSID, scan snapshots, search
text, or scan history.

Using SwiftUI locale environment alone is not enough as a design rule because
some BeaconTrace strings are resolved as `String` values before they reach a
view. The implementation must make the `L10n` path locale-aware through
locale-aware resource factory functions or a selected-localization lookup
helper. A fallback helper must resolve the selected localization explicitly,
not call a bundle API that follows only the process language.

## Consequences

Positive:

- Users can prepare English or Japanese screenshots without changing macOS.
- Fixture verification can cover both supported app languages.
- Existing System Default behavior remains available.
- The Settings Language section becomes actionable instead of explanatory only.

Negative:

- Some existing helper APIs may need locale-aware overloads.
- Tests must guard against mixed-language UI after switching.
- Future supported languages must update both the resource set and the picker.

## Implementation Rules

1. Represent language selection as a small app-defined value, not free-form
   user-entered locale identifiers.
2. Store the raw preference in `UserDefaults` through `SettingsStore`.
3. Repair missing, unknown, or unsupported stored values to System Default.
4. Apply the selected locale to the root view hierarchy for the main window and
   Settings window.
5. Make `L10n.string` and any related string-formatting helpers resolve using
   the selected app language when the choice is not System Default.
6. Keep FormatStyle usage modern. If a formatted string is resolved outside a
   SwiftUI `Text`, explicitly account for the selected locale.
7. Store scan failures as localizable failure identities or resource keys
   instead of already localized display strings when the text can remain
   visible across a language switch.
8. Keep CSV header language unchanged in this task.
9. Add language picker strings to `Localizable.xcstrings`, generated
   `Localizable.strings`, and the hand-written localization helpers.
10. Verify the exact Swift/Foundation localization API during implementation
   before committing to a helper shape.
11. Do not introduce third-party localization frameworks.

## Alternatives Considered

| Alternative | Decision | Reason |
| --- | --- | --- |
| Keep OS-driven only | Rejected | Does not satisfy app-local screenshot, demo, and support workflows. |
| Relaunch with `AppleLanguages` | Rejected for first implementation | Makes a Settings change feel indirect and process-global. |
| Screenshot-only language setting | Rejected | Creates two language models and does not help normal app use. |
| Free-form locale code entry | Rejected | Invites unsupported partial translations and invalid stored values. |

## Validation

The implementation must pass:

1. `SettingsStore` tests for default, persistence, and unknown-value repair.
2. Localization tests proving English and Japanese output through both
   SwiftUI-resource and `L10n.string` bridge paths, including interpolated
   strings, security/accessibility detail text, Privacy Mode help text, and one
   formatted UI value.
3. Existing settings, privacy, security, chart, table, scan, and export tests.
4. `script/verify_localization_resources.sh`.
5. Runtime fixture inspection with English override and Japanese override,
   including main-window, Settings-window, accessibility, help/tooltip, and
   failed-state surfaces.

## External References

- Apple Developer Documentation: SwiftUI `EnvironmentValues.locale`
