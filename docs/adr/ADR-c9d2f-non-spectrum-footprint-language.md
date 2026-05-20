# Non-Spectrum Footprint Language

## Metadata

- **ID**: ADR-c9d2f
- **Type**: Architecture Decision Record
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Proposed
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-z3k9m](../analysis/AN-z3k9m-channel-footprint-language-analysis.md), [AN-h8q4v](../analysis/AN-h8q4v-advertised-channel-footprint-graph-analysis.md)
- **Requirements**: [FR-q6v8n](../requirements/FR-q6v8n-channel-footprint-copy-and-help.md), [FR-b2x9k](../requirements/FR-b2x9k-advertised-channel-footprint-graph.md)
- **Related ADRs**: [ADR-r6m3q](ADR-r6m3q-advertised-footprint-rendering-semantics.md), [ADR-esxfh](ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-w8n4f](../tasks/T-w8n4f-channel-footprint-copy-and-help/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

The channel-footprint graph is easy to over-explain or mislabel. Users may read
wide shapes as traffic, congestion, continuous transmission, or measured RF
power. Developers may also reuse "occupancy" because the current chart and model
use that word.

FR-q6v8n defines the required copy. This ADR records the terminology decision so
future UI, accessibility, docs, and implementation names stay aligned.

## Decision

BeaconTrace will use advertised-footprint language for the channel-width graph.

The decision has these parts:

1. The primary user-facing name is "Channel Footprint".
2. "Channel Width and Signal Strength" is the preferred descriptive alternate.
3. "Advertised Channel Width" is reserved for technical labels and details.
4. "Channel Occupancy" is not used for this graph in visible UI,
   accessibility, help, or export labels.
5. RSSI is always described as signal strength.
6. Channel utilization is described only as a separate busy-time metric.
7. Help copy explicitly says the graph is not measured spectrum.
8. Beginner copy uses AP or network where that is clearer.
9. Technical copy uses BSS/BSSID where precision matters.
10. Unknown or not-exposed API states are named directly rather than hidden.
11. Japanese copy uses localized terms for required labels and explanations;
    English technical terms may appear only when they are conventional product
    labels such as SSID, BSSID, RSSI, CoreWLAN, or Wi-Fi.

## Consequences

| Consequence | Handling |
| --- | --- |
| Existing strings need to change | Migrate graph-specific string keys and tests in T-w8n4f. |
| Some internal type names may remain temporarily inconsistent | Keep compatibility wrappers short-lived and avoid new public occupancy names. |
| Japanese terminology must be consistent | Choose チャネル or チャンネル during implementation and apply consistently in graph copy. |
| Tooltips become more educational | Keep visible labels concise and move longer explanations into help/details. |
| Accessibility output must carry the same caution | Include advertised-footprint and RSSI wording in accessible summaries. |

## Rejected Alternatives

| Alternative | Reason rejected |
| --- | --- |
| Keep "Channel Occupancy" and add a footnote | The title itself still implies utilization/occupancy. |
| Use "Congestion" for beginner clarity | The graph cannot prove congestion from RSSI and advertised width alone. |
| Use "Spectrum" as the graph name | The app is not measuring live spectral power. |
| Use only "Advertised Channel Width" | Accurate but too technical as the primary title. |
| Hide all technical terms | Tooltips and help need BSS, BSSID, primary channel, and wide center for accuracy. |

## Implementation Contract

1. New graph-facing string keys use footprint terminology.
2. Accessibility strings use the same terminology as visible copy.
3. Tooltip notes state "advertised footprint, not live spectrum" or equivalent.
4. Help text includes beginner and technical variants.
5. The UI does not use "traffic", "utilization", or "congestion" except when
   explicitly explaining that those are separate concepts.
6. Localization tests cover both English and Japanese output.
7. Implementation commits reference `FR-q6v8n` and `ADR-c9d2f`.
8. Implementation follows the existing `LocalizedStringResource` / `L10n`
   helper pattern unless the project intentionally migrates localization
   generation in a separate task.

## External References

- Apple Developer Documentation: `CWNetwork` -
  https://developer.apple.com/documentation/corewlan/cwnetwork
