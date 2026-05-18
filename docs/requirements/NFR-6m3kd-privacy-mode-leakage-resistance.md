# Privacy Mode Leakage Resistance

## Metadata

- **ID**: NFR-6m3kd
- **Type**: Non-Functional Requirement
- **Category**: Security
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Privacy reviewer, security reviewer, QA reviewer, accessibility reviewer
- **Status**: Accepted
- **Date**: 2026-05-18

## Links

- **Analysis**: [AN-u7n4q](../analysis/AN-u7n4q-privacy-mode-sharing-analysis.md)
- **Requirements**: [FR-q9x2p](FR-q9x2p-privacy-mode-sensitive-display-redaction.md), [NFR-ubj4m](NFR-ubj4m-visual-verification-confidence.md)
- **Related ADRs**: [ADR-ifyc8](../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md), [ADR-h4s9a](../adr/ADR-h4s9a-privacy-mode-display-redaction.md)
- **Tasks**: [T-p8r2v](../tasks/T-p8r2v-privacy-mode-redaction/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

A superficial redaction can still leak sensitive identifiers through string
length, sorting behavior, tooltips, accessibility labels, hidden views, copied
text, logs, screenshots, or test artifacts. Privacy Mode needs a validation
bar that catches those indirect channels.

## Requirement

Privacy Mode must resist common display, accessibility, export, logging, and
artifact leakage paths for SSID, BSSID, and connected AP identity.

## Quality Rules

1. Privacy aliases must not preserve source string length.
2. BSSID redaction must not preserve address length, separators, OUI, or vendor
   prefixes.
3. Stable aliases may be deterministic within a snapshot or app session, but
   they must not require persisting raw identifiers.
4. Alias stability scope is the current rendered scan snapshot. A new scan or
   app restart may produce a new alias map unless a future ADR justifies a
   broader scope.
5. One privacy display context must be constructed from the scan snapshot before
   filtering, table modeling, chart modeling, or legend modeling. The same
   `NetworkObservationID` must receive the same alias across all presentation
   surfaces for that snapshot.
6. Raw `NetworkObservationID.value` or `description` may be used only as
   private non-rendered identity. Tests and code review must prove it does not
   reach UI, tooltips, accessibility, logs, exports, copy output, or screenshots
   in Privacy Mode.
7. Presentation models must be testable without CoreWLAN or Location Services.
8. Views should receive privacy-safe display strings instead of computing
   redaction ad hoc at each call site.
9. SwiftUI `.privacySensitive()` and `.redacted(reason: .privacy)` may be used
   as secondary defenses, but acceptance must not depend on skeleton redaction
   hiding all sensitive values.
10. Privacy Mode sorting, tie-breaks, table `TableColumn(value:)`, search,
    copy/help/accessibility strings, and chart legend ordering must use safe
    aliases or non-identifier radio metrics only.
11. OSLog output must continue to mark error details private and must not add
   per-network raw SSID/BSSID logging.
12. Visual validation artifacts committed to the repository must use fixture data
   or Privacy Mode.
13. Accessibility validation must be treated as a first-class privacy check, not
   a visual-only afterthought.
14. Critical Privacy Mode explanations must be available as visible text or
    accessibility help, not only hover tooltips.

## Acceptance Criteria

1. Unit tests include fixture SSIDs and BSSIDs with unique sentinel strings and
   prove those sentinels are absent from privacy-mode presentation output.
2. Unit tests cover table row models, signal chart models, channel occupancy
   models, connected-state display behavior, and hidden/absent identifier cases.
3. Unit tests prove aliases do not expose source length for short, long, hidden,
   and duplicate SSID cases.
4. Unit tests prove the same `NetworkObservationID` has the same alias in table
   rows, strongest-signal rows, channel occupancy rows, legend rows, and
   accessibility rows for one rendered snapshot.
5. Unit tests with equal RSSI and sentinel SSIDs prove raw lexical order does
   not determine visible Privacy Mode ordering.
6. Unit tests cover alias reset on new scan or app restart.
7. Unit tests prove only the `privacyModeEnabled` boolean persists. Alias maps,
   raw query text, selected BSSID, and scan snapshots must not survive app
   relaunch.
8. Code search after implementation finds no newly added raw identifier display
   path that bypasses the presentation privacy context.
9. Static review covers all `Logger` and `OSLog` call sites. A failure-path
   validation using sentinel identifiers proves logs and diagnostics do not
   include raw SSID/BSSID values.
10. `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test`
   succeeds before completion when the local Xcode toolchain is available.
11. `./script/build_and_run.sh --verify-fixture` succeeds as a launch smoke
   check before completion.
12. Runtime fixture inspection confirms Privacy Mode can be enabled and the main
   app window shows no raw fixture SSID/BSSID values.
13. Accessibility Inspector or VoiceOver inspection confirms fixture sentinel
   absence from the accessibility tree.
14. Documentation and UI copy describe this as display redaction or Privacy Mode,
   not as full anonymization.

## Required Fixture Matrix

Privacy Mode tests and fixture inspection must cover:

1. Short sentinel SSID.
2. Long sentinel SSID.
3. Duplicate SSIDs with different BSSIDs.
4. Hidden SSID with BSSID.
5. SSID with missing BSSID.
6. Both SSID and BSSID missing.
7. Connected AP.
8. 2.4 GHz, 5 GHz, and 6 GHz bands.
9. Missing width and wide-channel width cases.
10. Equal RSSI rows with different sentinel SSIDs.

## External References

- Apple Developer Documentation: OSLogPrivacy
- Apple Developer Documentation: SwiftUI `privacySensitive(_:)`
- Apple Developer Documentation: SwiftUI `redacted(reason:)`
