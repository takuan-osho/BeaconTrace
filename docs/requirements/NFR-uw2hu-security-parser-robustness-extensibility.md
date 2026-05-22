# Security Parser Robustness and Extensibility

## Metadata

- **ID**: NFR-uw2hu
- **Type**: Non-Functional Requirement
- **Category**: Reliability, Security, Maintainability
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Security protocol reviewer, QA reviewer, future-standards reviewer
- **Status**: Proposed
- **Date**: 2026-05-22

## Links

- **Analysis**: [AN-vnmz1](../analysis/AN-vnmz1-wifi-security-display-analysis.md)
- **Requirements**: [FR-amenh](FR-amenh-wifi-security-determination-spec.md), [FR-b8nce](FR-b8nce-wifi-security-ui-display-spec.md)
- **Related ADRs**: [ADR-9ju7x](../adr/ADR-9ju7x-ie-primary-security-model.md)
- **Tasks**: [T-6f20k](../tasks/T-6f20k-wifi-security-display/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

Beacon and Probe Response information elements are untrusted byte sequences.
BeaconTrace must parse them defensively and preserve unknown values so future
standards can be supported without losing evidence in current scan captures.

## Quality Attributes

| Attribute | Requirement |
| --- | --- |
| Reliability | Malformed or truncated IEs must not crash the app. |
| Security | Parser code must validate lengths before reading every field. |
| Maintainability | Unknown suite selectors and extension elements must be preserved for future mapping. |
| Testability | Every parser branch must be reachable through deterministic unit fixtures. |
| User trust | Warnings must identify evidence and source rather than overstate certainty. |

## Robust Parsing Requirements

1. Every IE parser must validate the element length before reading body bytes.
2. Every count field must be checked for multiplication overflow and remaining
   body length before iterating.
3. Missing optional fields must produce `nil` or an explicit warning rather
   than a default that looks authoritative.
4. Duplicate suites must be de-duplicated only after raw evidence is stored or
   after diagnostics no longer need duplicate position data.
5. Vendor IEs with the wrong OUI or type must be ignored as WPA evidence but may
   be retained as raw vendor evidence if future diagnostics need it.
6. Malformed RSN or WPA data must not cause the app to relabel the network as
   Open unless the Privacy bit and source evidence prove that Open is the best
   available fallback.
7. Parser results must include warnings that can be surfaced in developer
   details.

## Extensibility Requirements

1. `SecuritySuiteSelector` or equivalent must store OUI bytes and suite type.
2. First-class names must be layered on top of raw selectors, not replace them.
   Equality and hashing must use raw OUI, suite type, and selector role rather
   than the current known-name mapping.
3. Unknown AKM, pairwise cipher, group cipher, and group management cipher
   selectors must survive model initialization, filtering, sorting, normal UI
   warning display, developer-detail raw display, and accessibility output.
4. The model must be able to add Wi-Fi 7 selectors such as SAE-EXT-KEY,
   FT-SAE-EXT-KEY, GCMP-256, BIP-CMAC-128, and BIP-GMAC-256 without changing
   saved fixture shape. Cipher selector mapping must remain role-sensitive so
   management ciphers are not mislabeled as pairwise or group data ciphers.
5. RSNXE, RSN Override, and MLO-related elements must have an explicit
   `SecurityExtensionEvidence` or equivalent raw element path even before
   BeaconTrace derives first-class labels from them.
6. CoreWLAN classification conversions must include an unknown raw-value path at
   conversion boundaries that can expose raw integers, and must use
   `@unknown default` or equivalent handling. Because `supportsSecurity(_:)`
   cannot enumerate unqueried future cases, newly available SDK cases must be
   added to the explicit query list when the project adopts a newer SDK.

## Warning Requirements

Warnings must be source-backed and non-absolute. Required warning categories:

1. Malformed RSN IE.
2. Malformed WPA vendor IE.
3. Missing PMF evidence for a mode that normally requires PMF.
4. TKIP present.
5. Unknown AKM selector.
6. Unknown cipher selector.
7. Inconsistent WPA3 Enterprise 192-bit evidence.
8. 6 GHz unusual security evidence.
9. CoreWLAN classification differs from advertised IE evidence.
10. IE source unavailable, CoreWLAN fallback used.
11. Unsupported or inconsistent OWE combination.
12. Unsupported or inconsistent WPA2/WPA3 transition PMF combination.
13. Known security label with unknown selector in a non-required role.

## Performance Boundaries

1. Parser runtime must be linear in the size of the IE byte buffer.
2. Parser logic must not allocate unbounded nested collections from attacker
   controlled count fields.
3. The scanner may parse each BSS independently and should avoid global state
   except for optional OWE transition relationship resolution.
4. UI display derivation must be deterministic and side-effect free so tests can
   run without CoreWLAN.

## Test Requirements

Unit tests must include:

1. Empty IE data.
2. Non-security IE data.
3. Truncated IE header.
4. IE body shorter than its declared length.
5. RSN body shorter than version plus group cipher.
6. Pairwise count exceeding remaining length.
7. AKM count exceeding remaining length.
8. Missing optional group management cipher.
9. Malformed RSN with privacy true, privacy false, and privacy unknown; assert
   Open is not emitted unless source evidence proves it.
10. Malformed WPA vendor IE with privacy true, privacy false, and privacy
    unknown; assert Open is not emitted unless source evidence proves it.
11. Valid WPA vendor IE with TKIP.
12. Vendor IE with non-WPA OUI.
13. WPA vendor IE plus RSN IE mixed fixtures with PSK, 802.1X, TKIP, and CCMP
    combinations; assert main label, badge, warning, and detail behavior for
    representative Personal, Enterprise, and RSN PSK+SAE combinations.
14. WPA vendor IE plus RSN PSK+SAE mixed fixture with inconsistent PMF; assert
    unsupported or inconsistent transition with legacy WPA warning.
15. PSK-only RSN.
16. PSK+SAE RSN with valid transition PMF.
17. PSK+SAE RSN with inconsistent PMF.
18. SAE-only RSN with required PMF.
19. SAE-only RSN without required PMF.
20. OWE-only RSN with required PMF.
21. OWE-only RSN with missing or unknown PMF.
22. 6 GHz OWE without MFPR warning fixture.
23. Mixed OWE plus PSK, SAE, or 802.1X RSN.
24. OWE Transition fixtures for both linked BSSs and one-sided evidence.
25. 802.1X, 802.1X-SHA256, Suite-B, and Suite-B-192 fixtures.
26. WPA2/WPA3-Enterprise Transition fixture with legacy 802.1X, WPA3
    Enterprise AKM, MFPC true, and MFPR false.
27. WPA3 Enterprise 192-bit complete fixture.
28. WPA3 Enterprise 192-bit negative fixtures for missing or mismatched AKM,
    pairwise cipher, group cipher, group management cipher, and PMF.
29. WPA3 Enterprise 192-bit negative fixture proving AKM `00-0F-AC:13` alone
    does not produce the 192-bit label unless a future standards-backed FT
    192-bit rule is explicitly added.
30. SAE-EXT-KEY and FT-SAE-EXT-KEY fixtures.
31. Unknown AKM, pairwise cipher, group cipher, and group management cipher
    fixtures that assert normal warning display and developer raw display.
32. BIP-CMAC-128 fixture that recognizes selector `00-0F-AC:6` only in the
    group management cipher role, with negative pairwise and group cipher
    fixtures preserving the selector as unknown.
33. Known-plus-unknown selector fixtures for non-required and required roles.
34. RSNXE, RSN Override, and MLO raw extension evidence retention fixtures.
35. 6 GHz warning fixtures.
36. CoreWLAN-only fallback fixture.
37. CoreWLAN disagreement fixture.
38. CoreWLAN full-set display-order fixture covering dynamic, mixed, generic,
    known, unknown, and `unknownRawValue` classifications; assert stable display
    and serialized order.
39. CoreWLAN unknown raw-value conversion fixture for conversion boundaries that
    can expose raw integer values.

## Acceptance Criteria

1. Fuzz-like malformed byte fixtures do not crash parser tests.
2. All unknown suite selectors are retained as raw OUI/type values.
3. Warning categories are typed and testable.
4. Parser output can be rendered without CoreWLAN.
5. CoreWLAN fallback output identifies that it is a fallback.
6. Wi-Fi 7 and future selectors can be added as names without changing raw
   selector storage.
7. Malformed RSN and WPA fixtures prove Open is emitted only when source
   evidence supports Open.
8. Unknown selectors round-trip through each selector role, model creation,
   filtering/sorting, normal warning display, developer raw display, and
   accessibility output.
9. Role-specific selector decoding preserves invalid-role selectors as unknown
   raw evidence instead of silently normalizing them to a known name.
10. RSNXE, RSN Override, and MLO raw extension evidence are retained.
11. Unit test coverage includes all test requirements in this document or a
   documented reason when a fixture cannot yet be produced from available scan
   data.

## External References

- [FR-amenh](FR-amenh-wifi-security-determination-spec.md)
- Local macOS SDK: `CoreWLANTypes.h` `CWSecurity` enum.
