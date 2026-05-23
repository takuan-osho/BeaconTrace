# App Language Override

## Metadata

- **ID**: FR-9pug6
- **Type**: Functional Requirement
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: macOS SwiftUI reviewer, localization reviewer, QA reviewer
- **Status**: Accepted
- **Date**: 2026-05-23

## Links

- **Analysis**: [AN-1n3l4](../analysis/AN-1n3l4-app-language-override-analysis.md)
- **Requirements**: N/A - This is the primary language override requirement
- **Related ADRs**: [ADR-8jmii](../adr/ADR-8jmii-app-language-override-policy.md), [ADR-ifyc8](../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-l5a4a](../tasks/T-l5a4a-app-language-override/design.md)
- **Superseded Policy**: [T-g8yte design](../tasks/T-g8yte-settings-i18n/design.md), [T-g8yte plan](../tasks/T-g8yte-settings-i18n/plan.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

BeaconTrace currently localizes UI text through bundled English and Japanese
resources, but the app follows the user's macOS language. The Settings window
contains a Language section that explains this behavior without offering a
control. Users need to switch BeaconTrace itself to a supported language from
inside the app.

## Requirement

BeaconTrace must allow users to choose the app UI language from the app
Settings window while preserving System Default as the default behavior.

## Functional Behavior

1. The General tab in Settings must include a language picker in the Language
   section.
2. The picker must offer at least:
   - System Default.
   - English.
   - Japanese.
3. System Default must remain the default for new installs and for existing
   users with no stored language preference.
4. Selecting English or Japanese must force BeaconTrace's app UI to that
   language regardless of the current macOS language.
5. Selecting System Default must return BeaconTrace to macOS-driven language
   behavior.
6. The selected language must persist as a nonsensitive user preference.
7. Unknown or unsupported stored language values must be repaired to System
   Default on launch, and the bad persisted raw value must be removed or
   rewritten so the repair survives the next reload.
8. Language changes must apply to the main window and Settings window without
   requiring a new scan.
9. The implementation should update visible UI immediately after the selection
   changes. If a specific system-provided surface cannot update immediately,
   the limitation must be documented in the task plan validation log.
10. The override must apply consistently to:
    - Main window toolbar labels and status text.
    - Sidebar filters and empty states.
    - Table column labels and row display text.
    - Chart titles, axis labels, legends, annotations, and empty states.
    - Settings labels and descriptions.
    - Privacy Mode labels and explanations.
    - Security labels, badges, warnings, and detail text.
    - Accessibility labels, values, descriptions, and help text.
    - Help tooltips.
11. The implementation must account for the existing `L10n.string` bridge and
    any formatted strings that are resolved outside SwiftUI `Text`.
12. The language override must not modify macOS System Settings and must not
    write process-global `AppleLanguages` defaults at runtime.
13. CSV headers must remain governed by the existing export compatibility
    policy and stay English unless a future export-localization requirement
    changes that behavior.
14. All new user-facing strings must be added through
    `Localizable.xcstrings`, generated `Localizable.strings` resources, and
    `LocalizedStringResource` / `L10n` helper updates following the current
    localization-source cleanup policy.
15. Existing scan failure state must retain a localizable failure identity or
    resource key instead of only a localized `String`, so an already visible
    failed state can update when the app language changes.
16. UI-visible numbers, dates, times, intervals, and other formatted values
    produced outside SwiftUI `Text` must apply the selected app locale rather
    than silently using the process/system locale.
17. BeaconTrace-owned strings must be verified separately from invariant
    protocol terms and user/network-provided data. Terms such as `BSSID`,
    `RSSI`, `dBm`, `macOS`, `CoreWLAN`, `WPA3`, cipher names, raw selector
    text, fixture SSIDs, and scanned network identifiers may remain unchanged
    when they are domain data rather than app-owned prose.
18. The Settings language picker must be keyboard-operable and accessible. It
    must expose a localized accessible name, current value, option names, and a
    non-hover explanation through visible text or accessibility help.

## Acceptance Criteria

1. A new install shows System Default selected in Settings.
2. A user can switch BeaconTrace to English from Settings on a Japanese macOS
   language configuration.
3. A user can switch BeaconTrace to Japanese from Settings on an English macOS
   language configuration.
4. A user can return to System Default and see the app follow macOS language
   behavior again.
5. The selected language persists after app relaunch.
6. Unknown stored values are repaired to System Default and do not crash launch.
7. The main window, Settings window, table, charts, toolbar, sidebar, Privacy
   Mode text, security detail text, accessibility strings, and help text show
   the selected language for BeaconTrace-owned prose after switching, allowing
   documented invariant technical terms and user/network-provided data.
8. Deterministic tests cover `SettingsStore` persistence and repair behavior
   for language selection.
9. Localization tests cover locale-specific output for direct SwiftUI
   resources, simple `L10n.string`, interpolated `L10n` strings,
   security/accessibility detail text, Privacy Mode help text, and at least one
   numeric formatted UI value.
10. Runtime fixture verification demonstrates English override and Japanese
    override without changing global macOS language settings.
11. `script/verify_localization_resources.sh` passes after adding the language
    picker strings.
12. Accessibility verification inspects localized `accessibilityLabel`,
    `accessibilityValue`, `accessibilityHint`, and accessibility help or
    description for the language picker, Privacy Mode, sidebar search state,
    one table row, one security detail surface, and one chart accessibility
    item after switching to English and Japanese.
13. Keyboard verification confirms the Settings language picker can be reached
    and changed with keyboard navigation, announces the selected value, and
    keeps focus predictable after the language changes.
14. Repair tests seed an invalid raw stored language value, initialize
    `SettingsStore`, assert System Default is selected, assert the stored raw
    value is removed or rewritten, and reload the store to prove persistence.
15. Runtime fixture verification follows a documented protocol with two
    isolated process-language baselines, without writing global
    `AppleLanguages`: a Japanese baseline where the picker is changed to
    English, then returned to System Default; and an English baseline where the
    picker is changed to Japanese, then returned to System Default. Each run
    must reset or isolate the language preference, capture expected
    owned-string evidence from both main and Settings windows, and inspect
    accessibility/help surfaces.
16. Failed scan re-localization must be verified deterministically, preferably
    with an injected failing scanner or fixture failure mode. The check must
    render a failure, switch app language without triggering a new scan, and
    assert the same failed state re-renders from its stored identity or resource
    key in the selected app language.

## Non-Goals

- Do not add third-party localization frameworks.
- Do not add a general translation-management system.
- Do not localize CSV headers in this requirement.
- Do not change the app's supported language list beyond English and Japanese.
- Do not change macOS System Settings or require users to relaunch with
  `-AppleLanguages`.
- Do not make Info.plist or Finder metadata runtime-switchable.

## External References

- [AN-1n3l4 App Language Override Analysis](../analysis/AN-1n3l4-app-language-override-analysis.md)
