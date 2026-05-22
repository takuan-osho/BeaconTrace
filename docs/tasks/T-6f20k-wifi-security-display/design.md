# Wi-Fi Security Display

## Metadata

- **ID**: T-6f20k
- **Type**: Task Design
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Security protocol reviewer, macOS API reviewer, UI/i18n reviewer, QA and future-standards reviewer
- **Status**: Not Started
- **Date**: 2026-05-22

## Links

- **Analysis**: [AN-vnmz1](../../analysis/AN-vnmz1-wifi-security-display-analysis.md)
- **Requirements**: [FR-amenh](../../requirements/FR-amenh-wifi-security-determination-spec.md), [FR-b8nce](../../requirements/FR-b8nce-wifi-security-ui-display-spec.md), [NFR-uw2hu](../../requirements/NFR-uw2hu-security-parser-robustness-extensibility.md)
- **Related ADRs**: [ADR-9ju7x](../../adr/ADR-9ju7x-ie-primary-security-model.md), [ADR-ifyc8](../../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-6f20k plan](plan.md), [T-sec01](../T-sec01-security-kind-modeling/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Objective

Implement rich Wi-Fi security display by parsing RSN and WPA information
elements, preserving raw suite selectors, merging those results with CoreWLAN
classifications, and rendering concise localized labels with detailed evidence.

## Design Overview

The implementation should be split into four layers:

1. Byte parsers for RSN IE, WPA vendor IE, and extension evidence.
2. Domain models that preserve raw selectors, recognized names, PMF, warnings,
   and source priority.
3. Merge logic that combines parsed advertised security with CoreWLAN
   classifications.
4. UI formatting logic for labels, badges, detail rows, tooltips,
   accessibility, and localization.

```mermaid
flowchart TD
  Scanner["CoreWLANScanner"]
  IE["CWNetwork.informationElementData"]
  Parser["SecurityInformationElementParser"]
  CoreWLAN["CoreWLAN supportsSecurity checks"]
  Merge["SecurityMergePolicy"]
  Model["WiFiSecurityInfo"]
  Display["SecurityDisplayModel"]
  UI["Network table and details UI"]

  Scanner --> IE
  IE --> Parser
  Scanner --> CoreWLAN
  Parser --> Merge
  CoreWLAN --> Merge
  Merge --> Model
  Model --> Display
  Display --> UI
```

## Proposed Swift Types

Keep names aligned with the project during implementation, but preserve these
responsibilities.

```swift
public struct SecuritySuiteSelector: Hashable, Sendable {
    public var oui: SecurityOUI
    public var suiteType: UInt8
    public var role: SecuritySuiteRole
}

public enum CoreWlanSecurityClassification: Hashable, Sendable {
    case open
    case wep
    case dynamicWEP
    case wpaPersonal
    case wpaPersonalMixed
    case personal
    case wpaEnterprise
    case wpaEnterpriseMixed
    case enterprise
    case wpa2Personal
    case wpa2Enterprise
    case wpa3Personal
    case wpa3Enterprise
    case wpa3Transition
    case owe
    case oweTransition
    case unknown
    case unknownRawValue(Int)
}

public enum SecurityDataSource: Hashable, Sendable {
    case parsedBeaconIE
    case parsedProbeResponseIE
    case coreWLANInformationElements
    case coreWLAN
    case derived
}

public enum AdvertisedSecurityClassification: Hashable, Sendable {
    case open
    case wepOrInsecureLegacy
    case wpaPersonalLegacy
    case wpaEnterpriseLegacy
    case wpaWpa2PersonalLegacy
    case wpaWpa2EnterpriseLegacy
    case wpa2Personal
    case wpa2Enterprise
    case wpa2Wpa3EnterpriseTransition
    case wpa2Wpa3PersonalTransition
    case wpa3Personal
    case wpa3Enterprise
    case wpa3Enterprise192Bit
    case enhancedOpen
    case enhancedOpenTransition
    case unsupportedOrUnrecognizedRSN
    case unknown
}

public struct ParsedRSNInformationElement: Equatable, Sendable {
    public var version: UInt16
    public var groupCipher: SecuritySuiteSelector
    public var pairwiseCiphers: [SecuritySuiteSelector]
    public var akmSuites: [SecuritySuiteSelector]
    public var capabilities: RSNCapabilities?
    public var groupManagementCipher: SecuritySuiteSelector?
    public var rawSuiteSelectors: [SecuritySuiteSelector]
    public var extensionEvidence: [SecurityExtensionEvidence]
    public var warnings: [SecurityWarning]
}

public struct WiFiSecurityInfo: Equatable, Sendable {
    public var advertisedSecurity: AdvertisedSecurityClassification
    public var coreWlanClassifications: Set<CoreWlanSecurityClassification>
    public var hasPrivacyBit: Bool?
    public var hasRsnIE: Bool
    public var hasWpaVendorIE: Bool
    public var akmSuites: [AKMSuite]
    public var pairwiseCiphers: [CipherSuite]
    public var groupCipher: CipherSuite?
    public var groupManagementCipher: CipherSuite?
    public var pmfCapable: Bool?
    public var pmfRequired: Bool?
    public var isTransitionMode: Bool
    public var transitionKind: SecurityTransitionKind?
    public var rawSuiteSelectors: [RawSuiteSelector]
    public var extensionEvidence: [SecurityExtensionEvidence]
    public var warnings: [SecurityWarning]
    public var compatibilitySecurityKind: SecurityKind
    public var displayTitle: String
    public var displaySubtitle: String?
    public var detailLines: [String]
    public var sourcePriority: [SecurityDataSource]
}
```

The implementation may use richer typed detail rows internally, but it must be
able to produce the string detail lines required by FR-b8nce. Any display of
the CoreWLAN classification set must use a stable order.

`SecuritySuiteSelector` equality and hashing must be based only on raw OUI,
suite type, and selector role. Known names such as SAE, GCMP-256, or
BIP-GMAC-256 are derived through a mapping layer so future naming updates do not
change raw identity, de-duplication, or fixture comparisons.

The mapping layer must be role-sensitive. For example, RSN selector
`00-0F-AC:6` is `BIP-CMAC-128` only when decoded as a group management cipher;
the same raw selector in a pairwise cipher or group cipher field remains
unknown raw evidence for that role.

`compatibilitySecurityKind` is a temporary projection for existing
`SecurityKind` filters, sorting, CSV export, row models, and tests. It must be
derived from `advertisedSecurity` and preserved until a separate task migrates
those surfaces to the richer security model.

## Parser Design

1. Split the current parser into small functions for IE frame walking, RSN
   body parsing, WPA vendor body parsing, selector decoding, and final
   classification.
2. Keep every byte read guarded by length checks.
3. Treat OUI and suite type as raw data first.
4. Layer known suite names over raw selectors.
5. Parse optional RSN capabilities and group management cipher only when enough
   bytes remain.
6. Return typed warnings for malformed or truncated sections.
7. Preserve unknown suite selectors in `rawSuiteSelectors`, normal warnings,
   developer detail rows, and accessibility output.
8. Decode cipher suite names using the selector role, preserving invalid-role
   selectors as unknown raw evidence instead of applying a known name from
   another role.
9. Preserve RSNXE, RSN Override, and MLO-related raw extension evidence in
   `extensionEvidence`.

## Merge Policy

1. If parsed IE evidence is valid, derive `advertisedSecurity` from it.
2. If parsed IE evidence is missing or malformed, derive a fallback from
   CoreWLAN classifications.
3. If both are available, store both and attach a source-difference warning only
   for details unless the combination is security-relevant.
4. Store `sourcePriority` in the order actually used.
5. Do not let a single CoreWLAN classification overwrite a richer parsed
   transition mode.
6. Use `.coreWLANInformationElements` as the source when parsing
   `CWNetwork.informationElementData` unless Beacon or Probe Response provenance
   is proven.
7. Apply OWE Transition relationship evidence before generic Open fallback.
8. Gate normal WPA3 Personal, WPA2/WPA3 Personal transition, WPA2/WPA3
   Enterprise transition, OWE, and WPA3 Enterprise 192-bit labels on the
   consistency rules in FR-amenh.

## Display Generation

Display generation should be pure and testable:

1. `SecurityDisplayModel.title` from `AdvertisedSecurityClassification`.
2. `SecurityDisplayModel.badge` from advertised security, TKIP, PMF, and
   warnings.
3. `SecurityDisplayModel.detailLines` from AKM, ciphers, PMF, source,
   CoreWLAN, unknown-suite warnings, authentication, password requirement, and
   warnings.
4. `SecurityDisplayModel.tooltips` from state-specific copy in FR-b8nce.
5. Accessibility labels from the same semantic model, not from duplicated
   string switches.

## UI Placement

1. Keep the network table Security column short.
2. Show the safety badge next to or near the security label when layout allows.
3. Put AKM/cipher/PMF/source/CoreWLAN details in an inspector, disclosure row,
   popover, or tooltip.
4. Do not use color alone for badge meaning.
5. Keep ordinary-user warnings restrained; surface raw protocol detail in
   developer details or explicit expansion.
6. Every tooltip meaning must also be available through a focusable detail or
   accessibility surface.
7. Privacy mode redaction applies to normal details, developer details,
   OWE-transition peer identifiers, tooltips, and accessibility output.

## Localization Design

Add English and Japanese keys for:

1. Main labels.
2. Badge labels.
3. Detail row labels.
4. PMF values.
5. Source labels.
6. Difference labels.
7. Warning labels.
8. Tooltips.
9. Accessibility summaries.

Follow existing `LocalizedStringResource` and `L10n` helper patterns unless the
project intentionally moves to generated symbol accessors in a separate task.

## Test Design

Add focused tests for:

1. RSN field parsing.
2. WPA vendor field parsing.
3. PMF bit derivation.
4. Group management cipher parsing.
5. Role-sensitive cipher selector decoding, including BIP-CMAC-128 only in the
   group management cipher role.
6. Unknown selector preservation.
7. Unknown selector round-trip for AKM, pairwise, group, and group management
   roles.
8. WPA3 Personal, personal transition, and enterprise transition
   classification with valid and invalid PMF.
9. WPA3 Enterprise 192-bit complete and per-component incomplete evidence.
10. WPA vendor IE plus RSN IE mixed advertisement handling.
11. OWE-only, OWE PMF, OWE mixed, and OWE Transition display.
12. Unsupported or unrecognized RSN display.
13. RSNXE, RSN Override, and MLO raw extension evidence retention.
14. CoreWLAN-only fallback.
15. CoreWLAN ambiguous IE source labeling.
16. CoreWLAN disagreement display.
17. CoreWLAN full-set deterministic display order.
18. CoreWLAN unknown raw-value conversion.
19. Developer-mode difference expansion.
20. 6 GHz warning candidates.
21. Badge mapping.
22. English and Japanese label localization.
23. Accessibility strings.
24. Privacy-mode redaction across all security display surfaces.
25. Malformed IE fixtures from NFR-uw2hu.

## Migration Notes

1. Preserve existing `SecurityKind` behavior until richer security detail is
   wired through filtering and sorting intentionally. Use
   `compatibilitySecurityKind` as the adapter for existing filters, sorting, CSV
   export, row models, and tests.
2. Existing CSV output may continue to use the compatibility display name unless
   a separate export requirement adds security detail columns.
3. Existing tests for `SecurityKind` must remain green while richer tests are
   added.
4. Avoid introducing third-party parsing libraries.

## Commit Traceability

Implementation commits for this task should reference:

- `Implements: FR-amenh`
- `Implements: FR-b8nce`
- `Implements: NFR-uw2hu`
- `Related ADR: ADR-9ju7x`
- `Task: T-6f20k`

## External References

- [FR-amenh](../../requirements/FR-amenh-wifi-security-determination-spec.md)
- [FR-b8nce](../../requirements/FR-b8nce-wifi-security-ui-display-spec.md)
- [NFR-uw2hu](../../requirements/NFR-uw2hu-security-parser-robustness-extensibility.md)
