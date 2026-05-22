# Wi-Fi Security Display Analysis

## Metadata

- **ID**: AN-vnmz1
- **Type**: Analysis
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Security protocol reviewer, macOS API reviewer, UI/i18n reviewer, QA and future-standards reviewer
- **Status**: Active
- **Date**: 2026-05-22

## Links

- **Analysis**: [AN-e3s2i](AN-e3s2i-target-ui-ux-gap-analysis.md)
- **Requirements**: [FR-amenh](../requirements/FR-amenh-wifi-security-determination-spec.md), [FR-b8nce](../requirements/FR-b8nce-wifi-security-ui-display-spec.md), [NFR-uw2hu](../requirements/NFR-uw2hu-security-parser-robustness-extensibility.md)
- **Related ADRs**: [ADR-9ju7x](../adr/ADR-9ju7x-ie-primary-security-model.md), [ADR-ifyc8](../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-6f20k](../tasks/T-6f20k-wifi-security-display/design.md), [T-sec01](../tasks/T-sec01-security-kind-modeling/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Purpose

Turn the Wi-Fi security display prompt into an implementation-ready BeaconTrace
specification. The feature must show security in a way that is accurate for
people inspecting nearby Wi-Fi networks while preserving enough raw protocol
evidence for developer diagnostics, future Wi-Fi 7 support, and parser
regression tests.

## Source Prompt Trace

- **Source prompt ID**: `prompt-2026-05-22-wifi-security-display`
- **Source**: User-provided prompt in this Codex work session.
- **Scope**: Security classification, RSN IE and WPA vendor IE parsing,
  CoreWLAN merge behavior, UI labels, badges, localization, warnings, 6 GHz,
  Wi-Fi 7 extension points, and test cases.
- **Explicit split requested**: security determination specification and UI
  display specification must be separate documents.

## Current BeaconTrace Findings

BeaconTrace already has a first-pass security model:

1. `SecurityInfo` stores a typed `SecurityKind`.
2. `InformationElementParser` detects RSN IE, WPA vendor IE, PSK, SAE, OWE,
   enterprise AKM, TKIP, and CCMP.
3. `CoreWLANScanner` attaches partial CoreWLAN diagnostics from
   `supportsSecurity(_:)`.
4. The current parser does not model group cipher, group management cipher,
   PMF bits, RSN capabilities, WPA vendor cipher and AKM details, OWE
   transition relationships, WPA3 Enterprise 192-bit, raw suite selectors,
   RSNXE, RSN Override, or MLO-related extension evidence.
5. The current `CoreWLANSecurityDiagnostics` stores a small subset of
   `supportsSecurity(_:)` checks and does not preserve the full set of
   CoreWLAN classifications exposed by the local macOS SDK.

The current model is a useful foundation, but it is too lossy for the requested
detail surface. The new feature should expand the model rather than treating
the existing enum as the final protocol truth.

## Core Problem

CoreWLAN security values are useful but summarized. Beacon and Probe Response
information elements can advertise details CoreWLAN does not expose, including
AKM suites, pairwise ciphers, group cipher, PMF requirements, group management
cipher, OWE, Suite-B/192-bit combinations, SAE-EXT-KEY, and future raw suite
selectors.

BeaconTrace should therefore answer two related questions separately:

1. What did the AP advertise in beacon or probe-response information elements?
2. How did macOS summarize the same network through CoreWLAN?

A disagreement between those answers is not automatically a parser bug or AP
bug. It may be a macOS summary, API limitation, transition-mode shorthand,
hidden detail, missing information elements, malformed input, or an incomplete
scan result. The UI should preserve the distinction without alarming ordinary
users.

## Evidence Sources

| Source | Role | Trust boundary |
| --- | --- | --- |
| Parsed Beacon IE | Primary advertised-security source when available and valid | Must be length-checked and treated as untrusted bytes |
| Parsed Probe Response IE | Primary advertised-security source when beacon IE is unavailable or less complete | Must be length-checked and source-labeled |
| CoreWLAN `supportsSecurity(_:)` | macOS classification and fallback | Coarse summary; may return multiple supported classifications |
| Derived classification | BeaconTrace normalized label and badge | Must retain source and warnings used to derive the label |

## Derived Requirement Groups

### Security Determination

Security determination needs a structured model that records parsed protocol
facts before deriving display labels. Required facts include:

1. RSN version.
2. RSN group cipher.
3. RSN pairwise ciphers.
4. RSN AKM suites.
5. RSN capabilities.
6. PMF capable and PMF required bits.
7. Group management cipher.
8. WPA vendor IE version, ciphers, and AKM suites.
9. OWE and OWE Transition evidence.
10. WPA3 Personal SAE, PSK+SAE transition, SAE-only, H2E, and SAE-EXT-KEY
    evidence where exposed.
11. WPA3 Enterprise SHA256/SHA384/Suite-B/192-bit evidence.
12. Wi-Fi 7 and future raw suite selectors.

### UI Display

UI display needs concise labels backed by detail lines. The main label should
prefer advertised security from parsed IEs. Detail rows should show AKM,
ciphers, PMF, source, CoreWLAN classification, warnings, and unknown raw
selectors.

### Robustness and Future Extension

The parser must never crash on malformed IE data. Unknown suite selectors must
be preserved with OUI and suite type instead of being collapsed into only
`Unknown`, because newer standards and vendor extensions may appear before
BeaconTrace has first-class names for them.

## Decision Drivers

1. Accuracy for real AP advertisements matters more than matching a single
   CoreWLAN enum.
2. Normal users need short labels and restrained warnings.
3. Technical users need enough protocol evidence to diagnose transition modes,
   6 GHz constraints, PMF, and WPA3 Enterprise variants.
4. Parser code must be safe against arbitrary byte input.
5. The model must be open to future AKM and cipher suites without schema churn.
6. Localization must include Japanese and English labels from the start.

## Open Questions for Implementation

1. Whether BeaconTrace can reliably distinguish Beacon IE from Probe Response IE
   with current CoreWLAN data. If CoreWLAN exposes only a combined IE blob, use
   `parsedBeaconIE` for the current source only when the service boundary can
   prove beacon origin; otherwise source-label it as
   `coreWLANInformationElements`.
2. Whether H2E and OWE Transition evidence is available in the current scan data
   through RSNXE or related extension elements. If unavailable, preserve the raw
   extension element and show `Unknown / not advertised in captured data`.
3. Whether 6 GHz band detection is always available for scan results. If the
   band is unknown, do not apply 6 GHz warnings.
4. Whether existing `SecurityKind` should be expanded directly or wrapped by a
   new richer advertised-security type. Initial direction: keep
   `SecurityKind` as an explicit compatibility projection for existing filters,
   sorting, CSV export, row models, and tests; introduce a richer model for
   detail display, then migrate filters once the richer model is stable.

## External References

- Local macOS SDK: `CoreWLANTypes.h` lists `CWSecurity` cases through
  `kCWSecurityOWETransition` and `kCWSecurityUnknown`.
- Local macOS SDK: `CWNetwork.h` exposes `informationElementData` and
  `supportsSecurity(_:)`.
- Apple Developer Documentation: `CWNetwork` -
  https://developer.apple.com/documentation/corewlan/cwnetwork
