# IE-Primary Wi-Fi Security Model

## Metadata

- **ID**: ADR-9ju7x
- **Type**: Architecture Decision Record
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Security protocol reviewer, macOS API reviewer, UI/i18n reviewer, QA and future-standards reviewer
- **Status**: Proposed
- **Date**: 2026-05-22

## Links

- **Analysis**: [AN-vnmz1](../analysis/AN-vnmz1-wifi-security-display-analysis.md)
- **Requirements**: [FR-amenh](../requirements/FR-amenh-wifi-security-determination-spec.md), [FR-b8nce](../requirements/FR-b8nce-wifi-security-ui-display-spec.md), [NFR-uw2hu](../requirements/NFR-uw2hu-security-parser-robustness-extensibility.md)
- **Related ADRs**: [ADR-ifyc8](ADR-ifyc8-native-macos-wifi-analyzer-architecture.md), [ADR-esxfh](ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-6f20k](../tasks/T-6f20k-wifi-security-display/design.md), [T-sec01](../tasks/T-sec01-security-kind-modeling/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

BeaconTrace originally needed a simple security label for each scanned network.
The current model parses a subset of information elements and records a few
CoreWLAN diagnostics. The new feature requires much richer security display:
PMF, AKM suites, ciphers, WPA3 Enterprise 192-bit, OWE transition, Wi-Fi 7
selectors, and mismatch display between AP advertisement and macOS summary.

CoreWLAN exposes `CWSecurity` classifications and `supportsSecurity(_:)`, but
those values are summarized. Parsed RSN and WPA information elements expose the
advertised details that users and developers need for accurate security
inspection.

## Decision

BeaconTrace will use parsed Beacon or Probe Response information elements as
the primary source for advertised Wi-Fi security display.

CoreWLAN security classifications will be retained as `macOS classification`
evidence. They will be used for fallback only when information elements are
missing, unavailable, or malformed enough that BeaconTrace cannot derive a safe
advertised-security result.

The model will keep both layers:

1. `advertisedSecurity`: BeaconTrace's interpretation of parsed AP
   advertisement evidence.
2. `coreWlanClassifications`: one or more macOS security classifications
   reported by CoreWLAN.
3. `sourcePriority`: the source order used for the final display.
4. `warnings`: typed warnings for malformed bytes, unusual 6 GHz combinations,
   raw unknown selectors, PMF mismatches, and source differences.
5. `extensionEvidence`: raw RSNXE, RSN Override, MLO, or related extension
   evidence retained before first-class labels exist.

## Rationale

1. RSN and WPA IEs contain security details that CoreWLAN does not fully
   express.
2. Transition modes can legitimately appear as multiple related labels.
3. CoreWLAN summaries are still useful to show what macOS thinks the network
   supports.
4. Preserving raw suite selectors prevents BeaconTrace from discarding future
   standard evidence.
5. A source-prioritized model gives UI and tests a deterministic contract.

## Consequences

| Consequence | Handling |
| --- | --- |
| Security model becomes richer than the current `SecurityKind` enum | Introduce richer detail types while preserving compatibility with current filters until migration is intentional. |
| Parser code needs more boundary checks | Cover with NFR-uw2hu malformed fixtures and typed warnings. |
| CoreWLAN disagreement can look suspicious to users | Keep it in details/tooltips unless combined with a real warning. |
| More localization keys are required | Add English and Japanese labels, badges, warnings, and tooltips in the implementation task. |
| Future standards may outpace known enum cases | Store raw OUI/type selectors, raw extension evidence, and unknown CoreWLAN raw values when an API exposes them. |

## Rejected Alternatives

| Alternative | Reason rejected |
| --- | --- |
| Use `CWSecurity` as the only truth | It cannot express AKM, cipher, PMF, 192-bit, OWE transition details, or raw future selectors. |
| Treat CoreWLAN mismatch as parser failure | Differences can be caused by summary semantics or transition modes. |
| Hide CoreWLAN once IE parsing exists | macOS classification is useful diagnostic evidence and fallback. |
| Collapse unknown suites into `Unknown` only | This loses the OUI/type evidence needed for future support and debugging. |
| Put all security detail in the table row | Rows must stay scannable; details and tooltips carry nuance. |

## Implementation Contract

1. Parser output keeps raw selectors before normalizing to display labels.
2. Display labels derive from parsed advertised security when valid.
3. CoreWLAN classifications are stored as a collection and shown as macOS
   classifications.
4. Fallback output clearly says CoreWLAN fallback was used.
5. `CWNetwork.informationElementData` parsing uses a CoreWLAN IE source label
   unless Beacon or Probe Response provenance is proven.
6. Difference output names both sources.
7. 6 GHz warnings do not overstate AP invalidity.
8. Enhanced Open copy always says encrypted but not authenticated.
9. Compatibility projections keep existing `SecurityKind` filters, sorting, CSV
   export, row models, and tests stable until a separate migration task.
10. Implementation commits reference `FR-amenh`, `FR-b8nce`, `NFR-uw2hu`, and
   this ADR.

## External References

- Local macOS SDK: `CoreWLANTypes.h` `CWSecurity` enum.
- Local macOS SDK: `CWNetwork.h` `informationElementData` and
  `supportsSecurity(_:)`.
- Apple Developer Documentation: `CWNetwork` -
  https://developer.apple.com/documentation/corewlan/cwnetwork
