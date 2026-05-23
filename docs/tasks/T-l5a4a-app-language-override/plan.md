# App Language Override Plan

## Metadata

- **ID**: T-l5a4a
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: macOS SwiftUI reviewer, localization reviewer, QA reviewer
- **Status**: Phase 1 In Progress
- **Date**: 2026-05-23

## Links

- **Analysis**: [AN-1n3l4](../../analysis/AN-1n3l4-app-language-override-analysis.md)
- **Requirements**: [FR-9pug6](../../requirements/FR-9pug6-app-language-override.md)
- **Related ADRs**: [ADR-8jmii](../../adr/ADR-8jmii-app-language-override-policy.md), [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-l5a4a design](design.md)
- **Superseded Policy**: [T-g8yte design](../T-g8yte-settings-i18n/design.md), [T-g8yte plan](../T-g8yte-settings-i18n/plan.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Phases

### Phase 1: Traceable Documentation And API Spike

Status: In Progress.

1. Completed - Create `AN-1n3l4`, `FR-9pug6`, `ADR-8jmii`, and `T-l5a4a`.
2. Completed - Run adversarial documentation review with TDL, macOS SwiftUI,
   QA, and accessibility personas; fix accepted findings and re-review until
   no actionable findings remain.
3. Pending - Compile-verify the locale injection strategy for
   `LocalizedStringResource`, `String(localized:)`, and the existing
   `L10n.string` bridge.
4. Pending - Decide the smallest helper shape that prevents mixed-language UI.

### Phase 2: Settings State And Picker

Status: Not Started.

1. Pending - Add the app language selection type.
2. Pending - Add selected language persistence and repair behavior to
   `SettingsStore`.
3. Pending - Add settings store tests for defaults, persistence, invalid raw
   value repair, and repair persistence after reload.
4. Pending - Replace the explanatory-only Settings Language section with a
   native picker, localized description, keyboard behavior, and accessibility
   help/value coverage.

### Phase 3: Locale Application And Localization Bridge

Status: Not Started.

1. Pending - Apply the selected locale to the main window and Settings scene.
2. Pending - Make `L10n.string` and related helper paths selected-locale aware,
   using locale-aware resource factory functions or selected-localization
   lookup rather than process-language bundle lookup.
3. Pending - Keep scan failure state localizable at render time instead of
   storing only localized failure strings.
4. Pending - Apply the selected app locale to UI-visible FormatStyle output
   resolved outside SwiftUI `Text`.
5. Pending - Add language picker strings to `Localizable.xcstrings`, generated
   `Localizable.strings`, and helper symbols.
6. Pending - Add localization tests for English and Japanese override output
   across simple SwiftUI, simple `L10n`, interpolated `L10n`,
   security/accessibility detail, Privacy Mode help, and formatted UI values.

### Phase 4: Regression And Runtime Verification

Status: Not Started.

1. Pending - Run `script/verify_localization_resources.sh`.
2. Pending - Run targeted settings and localization tests.
3. Pending - Run the full Swift package test suite with the Xcode toolchain if
   available.
4. Pending - Run fixture app verification.
5. Pending - Run the fixture language protocol with isolated/reset language
   preference, exact picker actions, two process-language baselines
   (`ja` baseline to English override and `en` baseline to Japanese override),
   owned-string evidence for main and Settings windows, accessibility/help
   inspection, and System Default return verification for both baselines.
6. Pending - Verify failed scan re-localization with an injected failing
   scanner or fixture failure mode, switching language without starting a new
   scan.
7. Pending - Verify allowed invariant technical tokens and user/network data do
   not count as mixed-language failures.
8. Pending - Check CSV headers still follow the existing English export policy.

### Phase 5: Review And Closure

Status: Not Started.

1. Pending - Run macOS SwiftUI, localization, and QA review.
2. Pending - Fix accepted findings without widening scope.
3. Pending - Re-run affected tests and reviewer checks.
4. Pending - Update this plan's validation log and status.

## Acceptance Criteria

- Settings General includes a language picker with System Default, English, and
  Japanese.
- System Default remains the default and follows macOS language behavior.
- English and Japanese override the app UI language without changing macOS
  System Settings.
- The selected language persists across app relaunch.
- Invalid stored language values repair to System Default.
- Main window and Settings window update without requiring a new scan.
- Existing `L10n.string` paths do not remain stuck on the system language when
  an app override is selected.
- BeaconTrace-owned prose in table, chart, toolbar, sidebar, Settings, Privacy
  Mode, security detail, accessibility, and help text uses the selected app
  language after switching, while documented invariant technical tokens and
  user/network-provided data may remain unchanged.
- Existing failed scan text re-renders in the selected app language without a
  new scan.
- UI-visible formatted values computed outside SwiftUI `Text` use the selected
  app locale.
- Accessibility and keyboard verification covers the language picker, Privacy
  Mode, sidebar search state, one table row, one security detail surface, and
  one chart accessibility item.
- CSV header language remains unchanged.
- Localization resource verification and relevant tests pass.

## Validation Log

- 2026-05-23 - Created the app-language-override TDL chain to supersede the
  OS-driven-only language policy from `T-g8yte` while preserving System Default
  as the default behavior.
- 2026-05-23 - First adversarial documentation review found gaps in
  accessibility/help verification, Settings picker keyboard behavior, fixture
  protocol precision, invariant-token oracle, failed scan re-localization,
  FormatStyle locale handling, invalid raw-value repair persistence,
  selected-localization lookup specificity, reciprocal supersession links, and
  stale `T-g8yte` lifecycle status. Updated the docs to make those requirements
  explicit before re-review.
- 2026-05-23 - Second adversarial documentation review found remaining gaps in
  the two required opposite-language fixture baselines and deterministic failed
  scan re-localization verification, plus a stale README task label. Updated
  the runtime protocol and trace index before re-review.
- 2026-05-23 - Final adversarial documentation re-review by TDL,
  macOS SwiftUI, QA, and accessibility personas reported no actionable
  findings. Residual risks are implementation-time validation items already
  tracked in this plan.

## External References

- N/A - Derived from local analysis, requirements, ADR, and Apple SwiftUI
  locale documentation.
