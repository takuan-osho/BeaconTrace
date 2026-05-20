# Channel Footprint Language Analysis

## Metadata

- **ID**: AN-z3k9m
- **Type**: Analysis
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Active
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-h8q4v](AN-h8q4v-advertised-channel-footprint-graph-analysis.md), [AN-e3s2i](AN-e3s2i-target-ui-ux-gap-analysis.md)
- **Requirements**: [FR-q6v8n](../requirements/FR-q6v8n-channel-footprint-copy-and-help.md), [FR-b2x9k](../requirements/FR-b2x9k-advertised-channel-footprint-graph.md), [FR-cf9il](../requirements/FR-cf9il-target-ui-analysis-surface.md)
- **Related ADRs**: [ADR-c9d2f](../adr/ADR-c9d2f-non-spectrum-footprint-language.md), [ADR-r6m3q](../adr/ADR-r6m3q-advertised-footprint-rendering-semantics.md)
- **Tasks**: [T-w8n4f](../tasks/T-w8n4f-channel-footprint-copy-and-help/design.md), [T-p5w7d](../tasks/T-p5w7d-advertised-channel-footprint-graph/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Purpose

Turn the UI/UX wording prompt into a BeaconTrace copy specification. The goal
is to help users who are not Wi-Fi experts understand the channel-width graph
without confusing advertised channel footprint, RSSI, channel utilization,
traffic, congestion, or measured spectrum.

## Source Prompt Trace

- **Source prompt ID**: `prompt-2026-05-20-channel-footprint-copy-help`
- **Source**: User-provided prompt in this Codex work session.
- **Scope**: Japanese and English UI wording, tooltip wording, help text,
  beginner explanation, technical explanation, and forbidden terms.
- **Related source prompt**:
  `prompt-2026-05-20-channel-footprint-graph`, formalized separately in
  [AN-h8q4v](AN-h8q4v-advertised-channel-footprint-graph-analysis.md).

## Input Summary

The prompt asks for:

1. Japanese and English UI wording.
2. Tooltip wording.
3. Help explanation.
4. A short beginner explanation.
5. A detailed technical explanation.
6. Copy that explicitly avoids "channel occupancy", "actual radio
   distribution", "always uses this entire width", "traffic", and "congestion
   itself".
7. Copy that prefers "Channel Footprint", "Channel Width and Signal Strength",
   "advertised channel width", and "RSSI is received signal strength".

## Current BeaconTrace Copy Findings

BeaconTrace currently contains user-facing strings such as:

1. "Channel Occupancy".
2. "Estimated occupied channels".
3. Accessibility strings that list channel, width MHz, and RSSI dBm without
   explaining the footprint is advertised rather than live spectrum.

These strings were reasonable for an early prototype, but the new graph
semantics require stricter language. "Occupancy" is especially risky because
Wi-Fi channel utilization has a specific busy-time meaning. The app should
rename the graph before adding more detailed tooltips or help.

## Copy Principles

1. Use plain language first, then technical detail on demand.
2. Keep the graph name short.
3. State that RSSI is signal strength, not traffic or utilization.
4. State that shape width is advertised channel width or advertised frequency
   range, not proof that the AP is continuously transmitting across the full
   range.
5. Use BSS when precision matters, and AP/network when writing beginner copy.
6. Avoid "congestion" unless the sentence explains that this graph alone cannot
   determine congestion.
7. Avoid saying "spectrum" unless the sentence says this is not measured
   spectrum.
8. Keep tooltip labels concise and reserve longer education for help/details.

## Recommended Naming

| Surface | English | Japanese |
| --- | --- | --- |
| Primary graph title | Channel Footprint | チャネルフットプリント |
| Alternate graph title | Channel Width and Signal Strength | チャネル幅と信号強度 |
| Expert phrase | Advertised Channel Width | 広告チャネル幅 |
| Y-axis | RSSI dBm | RSSI dBm |
| Alternate y-axis | Signal Strength dBm | 信号強度 dBm |
| X-axis | Channel | チャネル |
| Tooltip note | Advertised footprint, not live spectrum | 広告された範囲であり、実測スペクトラムではありません |

## Wording Risks

| Risk | Example to avoid | Safer wording |
| --- | --- | --- |
| Utilization confusion | Channel occupancy | Channel footprint |
| Spectrum confusion | Actual radio distribution | Schematic view based on advertised width |
| Traffic confusion | This AP is using this much airtime | RSSI shows received signal strength |
| Overclaiming width | The AP is transmitting across this whole width | The BSS advertises this width as usable |
| SSID grouping | This network uses channel 36 | This BSS/AP uses primary channel 36 |

## Proposed Help Structure

The help content should have three layers:

1. One-sentence inline note near the graph.
2. Tooltip/detail note for each BSS.
3. Help popover or documentation section with beginner and technical detail.

This prevents the main dashboard from becoming text-heavy while still making
the graph semantics discoverable.

## Derived Requirement Candidates

1. BeaconTrace must provide Japanese and English graph titles, axis labels,
   tooltip labels, and help text for the channel-footprint graph.
2. BeaconTrace must replace user-facing "Channel Occupancy" wording for this
   graph.
3. BeaconTrace must include a short note that the graph is not measured
   spectrum.
4. BeaconTrace must explain primary channel and wide-channel center without
   requiring users to know 802.11 terminology.
5. BeaconTrace must explain that RSSI is signal strength and not channel
   utilization, traffic volume, or congestion.
6. BeaconTrace must describe 2.4 GHz overlap in beginner-friendly language.
7. BeaconTrace must include technical help that mentions MHz-based internal
   calculation, BSS/BSSID graph units, non-contiguous segments, puncturing, and
   unknown API-exposed values.

## Open Questions

1. Should the primary Japanese title use "チャネル" or "チャンネル"?
   Initial direction: match the existing app's "チャンネル" only if broad
   consistency is prioritized; otherwise prefer the technical term "チャネル" in
   this new graph spec and migrate consistently in one localization task.
2. Should the UI say AP or BSS?
   Initial direction: use AP/network for beginner text and BSS/BSSID in
   tooltips and technical help.
3. Should "advertised" be translated literally?
   Initial direction: use "広告" in technical labels and a natural explanation
   such as "使用可能として通知している" in beginner help.

## External References

- Apple Developer Documentation: `CWNetwork.informationElementData` via
  `CWNetwork` -
  https://developer.apple.com/documentation/corewlan/cwnetwork
- Apple Developer Documentation: `CWChannelWidth` -
  https://developer.apple.com/documentation/corewlan/cwchannelwidth
