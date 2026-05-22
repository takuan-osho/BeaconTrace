# Wi-Fi Security Display Plan

## Metadata

- **ID**: T-6f20k
- **Type**: Task Plan
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Security protocol reviewer, macOS API reviewer, UI/i18n reviewer, QA and future-standards reviewer
- **Status**: Not Started
- **Date**: 2026-05-22

## Links

- **Analysis**: [AN-vnmz1](../../analysis/AN-vnmz1-wifi-security-display-analysis.md)
- **Requirements**: [FR-amenh](../../requirements/FR-amenh-wifi-security-determination-spec.md), [FR-b8nce](../../requirements/FR-b8nce-wifi-security-ui-display-spec.md), [NFR-uw2hu](../../requirements/NFR-uw2hu-security-parser-robustness-extensibility.md)
- **Related ADRs**: [ADR-9ju7x](../../adr/ADR-9ju7x-ie-primary-security-model.md)
- **Tasks**: [T-6f20k design](design.md), [T-sec01](../T-sec01-security-kind-modeling/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Phases

### Phase 1: TDL Documentation

Status: Completed.

1. Completed - Create analysis document from the source prompt.
2. Completed - Create separate security determination and UI display
   requirements.
3. Completed - Create robustness and future-extensibility NFR.
4. Completed - Record the IE-primary security model ADR.
5. Completed - Create this task design and plan.
6. Completed - Run adversarial documentation review.
7. Completed - Fix accepted findings and repeat review until no actionable
   findings remain.
8. Completed - Commit and push the final documentation slices.

### Phase 2: Parser Expansion

Status: Not Started.

1. Add raw `SecuritySuiteSelector` storage.
2. Expand RSN parsing to version, group cipher, pairwise ciphers, AKM suites,
   RSN capabilities, PMF, and group management cipher.
3. Expand WPA vendor IE parsing to version, ciphers, and AKM suites.
4. Preserve RSNXE, RSN Override, and MLO raw extension evidence.
5. Add typed parser warnings.
6. Add malformed fixture coverage, including privacy true, privacy false, and
   privacy unknown.

### Phase 3: Classification and Merge Policy

Status: Not Started.

1. Add richer advertised-security classification.
2. Capture all relevant CoreWLAN classifications exposed by the SDK.
3. Add unknown raw-value CoreWLAN conversion support for boundaries that expose
   raw integer values.
4. Implement source-prioritized merge and fallback.
5. Label `CWNetwork.informationElementData` as CoreWLAN information elements
   unless Beacon or Probe Response provenance is proven.
6. Add CoreWLAN disagreement and fallback tests.
7. Add 6 GHz warning derivation.
8. Add OWE Transition precedence, WPA3 PMF gate, Personal and Enterprise
   transition PMF consistency, OWE-only consistency, mixed-known-unknown, and
   WPA3 Enterprise 192-bit consistency tests.
9. Add a WPA3 Enterprise 192-bit negative test for AKM `00-0F-AC:13` unless a
   future standards-backed FT 192-bit rule is explicitly added.
10. Add WPA vendor IE plus RSN IE mixed advertisement fixtures, including
    RSN PSK+SAE with valid and inconsistent PMF, and OWE PMF fixtures,
    including 6 GHz OWE without MFPR.
11. Add CoreWLAN full-set ordering tests for dynamic, mixed, generic, known,
    unknown, and `unknownRawValue` classifications.

### Phase 4: UI Display and Localization

Status: Not Started.

1. Add localized main labels, badges, detail labels, PMF values, warnings, and
   tooltips.
2. Add display model generation.
3. Update the network table and detail surface.
4. Add accessibility strings.
5. Add privacy-mode redaction across normal detail, developer detail, tooltips,
   and accessibility output.
6. Add localization and display mapping tests.

### Phase 5: Verification and Review

Status: Not Started.

1. Run SwiftPM tests with the Xcode toolchain.
2. Run localization verification script if localization resources change.
3. Run adversarial implementation review.
4. Fix accepted findings and repeat review until no actionable findings remain.

## Acceptance Criteria

- Documentation chain exists from analysis to requirements, ADR, design, and
  plan.
- Security determination and UI display specifications are separate documents.
- Parser design covers RSN IE, WPA vendor IE, PMF, OWE, WPA3 Personal, WPA3
  Enterprise, 6 GHz, Wi-Fi 7, and unknown suite selectors.
- UI design covers labels, badges, detail rows, difference display, Japanese and
  English copy, tooltips, and accessibility.
- Robustness design covers malformed input and future extension points.
- Documentation adversarial review finds no remaining actionable findings.
- Implementation phases are traceable to `FR-amenh`, `FR-b8nce`,
  `NFR-uw2hu`, and `ADR-9ju7x`.
- Implementation go/no-go requires parser tests for every required malformed,
  unknown selector, extension-evidence, OWE, PMF, WPA3 Enterprise 192-bit,
  CoreWLAN fallback, and disagreement fixture in NFR-uw2hu.
- Implementation go/no-go requires UI tests or pure display-model tests for
  main labels, badges, PMF values, source labels, difference copy, normal versus
  developer detail, privacy mode, and accessibility semantics.
- Implementation go/no-go requires localization verification for every English
  and Japanese string introduced by FR-b8nce.

## Validation Log

- 2026-05-22 - Created the Wi-Fi security display TDL chain from the source
  prompt and local SDK verification of `CWSecurity`, `informationElementData`,
  and `supportsSecurity(_:)`.
- 2026-05-22 - Cross-checked the expanded source prompts and added missing
  detail examples, unsupported RSN display, developer-mode difference output,
  OWE password/authentication wording, and the recommended Set-backed CoreWLAN
  classification shape.
- 2026-05-22 - First adversarial review found source provenance, UI
  accessibility/privacy, WPA3/OWE consistency, future extension, and test
  coverage gaps. Updated the specs and plan to address accepted findings.
- 2026-05-22 - Follow-up adversarial review found missing CoreWLAN cases,
  mixed WPA/RSN fixture gaps, OWE PMF gaps, WPA3 Enterprise transition gaps,
  and WPA3 Enterprise 192-bit selector ambiguity. Updated the specs and reran
  review.
- 2026-05-22 - Final security, macOS/CoreWLAN, UI/accessibility, and QA review
  passes reported no remaining findings.

## External References

- [ADR-9ju7x](../../adr/ADR-9ju7x-ie-primary-security-model.md)
