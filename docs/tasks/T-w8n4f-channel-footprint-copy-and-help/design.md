# Channel Footprint Copy and Help

## Metadata

- **ID**: T-w8n4f
- **Type**: Task Design
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Not Started
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-z3k9m](../../analysis/AN-z3k9m-channel-footprint-language-analysis.md)
- **Requirements**: [FR-q6v8n](../../requirements/FR-q6v8n-channel-footprint-copy-and-help.md), [FR-b2x9k](../../requirements/FR-b2x9k-advertised-channel-footprint-graph.md)
- **Related ADRs**: [ADR-c9d2f](../../adr/ADR-c9d2f-non-spectrum-footprint-language.md), [ADR-r6m3q](../../adr/ADR-r6m3q-advertised-footprint-rendering-semantics.md)
- **Tasks**: [T-w8n4f plan](plan.md), [T-p5w7d](../T-p5w7d-advertised-channel-footprint-graph/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Objective

Add localized graph wording, tooltip text, accessibility text, and help copy so
users understand that the channel-footprint graph shows advertised channel width
and RSSI, not live spectrum, traffic, utilization, or congestion.

## String Catalog Design

Add symbol keys to `Localizable.xcstrings` with manual extraction state. The
exact key names can follow project conventions, but the implementation should
cover this semantic set:

| Key intent | English | Japanese |
| --- | --- | --- |
| Graph title | Channel Footprint | チャネルフットプリント |
| Descriptive graph title | Channel Width and Signal Strength | チャネル幅と信号強度 |
| Advertised width label | Advertised Channel Width | 広告チャネル幅 |
| Inline note | Advertised channel footprint, not a live spectrum view. | 広告されたチャネル範囲の模式図です。実測スペクトラムではありません。 |
| Tooltip note | Advertised channel footprint, not live spectrum. | 広告されたチャネルフットプリントであり、ライブスペクトラムではありません。 |
| Beginner help | Wider shapes mean the AP advertises a wider Wi-Fi channel. Taller shapes mean the latest scan reported a stronger signal. This does not show traffic volume. | 横に広いほど、そのAPが広いWi-Fiチャネル幅を通知しています。高いほど、直近のスキャンで報告された信号が強いことを示します。通信量を表すグラフではありません。 |

Prefer adding dedicated keys for the longer help sections from FR-q6v8n rather
than composing paragraphs from many fragments. Follow the existing SwiftPM
resource shape by updating `Localizable.xcstrings` and the hand-written
`LocalizedStringResource` / `L10n` helpers; do not assume Xcode-generated string
symbol accessors are already available.

## UI Placement

1. Rename the graph panel title.
2. Rename the x-axis from "Estimated occupied channels" to "Channel" or
   "Wi-Fi Channel".
3. Keep the y-axis as "RSSI dBm" or "Signal Strength dBm".
4. Add a compact note below or near the graph title.
5. Add a help button or popover for beginner and technical explanations.
6. Add tooltip/detail text for graph entities.

## Accessibility Design

1. Accessible graph summaries must say advertised footprint, RSSI, and not live
   spectrum.
2. Entity accessibility values should include primary channel, width, RSSI, and
   uncertainty when relevant.
3. Avoid raw SSID/BSSID in privacy mode.
4. If Canvas is used by T-p5w7d, provide separate accessible rows or overlays
   because Canvas does not expose individual drawn shapes.

## Tests

Add or update tests for:

1. English graph title and note localization.
2. Japanese graph title and note localization.
3. Tooltip text does not contain "occupancy", "utilization", "traffic", or
   "congestion" unless used in a warning sentence.
4. Help text includes "not live spectrum" semantics in English and Japanese.
5. Accessibility formatting uses footprint terminology.
6. Privacy-mode graph strings hide raw SSID and BSSID.
7. Existing localization placeholder tests remain green.
8. Japanese tooltip labels are localized for primary channel, primary center
   frequency, wide-channel center frequency, unknown values, and data source.
9. Safe-word negative checks cover visible UI, tooltips, accessibility strings,
   and help text.
10. Uncertainty labels and values are localized for no uncertainty, unknown
    width, unknown band, invalid primary channel, ambiguous wide-channel center,
    and not exposed by API.

## Migration Notes

1. Do not translate every old "occupancy" internal symbol in the same pass if
   doing so makes the implementation risky.
2. Do replace visible graph labels, accessibility strings, tooltip strings, and
   help copy in the same pass.
3. Keep CSV export labels unchanged unless a later requirement adds footprint
   export fields.
4. If Japanese graph copy chooses "チャネル", consider a follow-up consistency
   task for existing "チャンネル" strings.

## Commit Traceability

Implementation commits for this task should reference:

- `Implements: FR-q6v8n`
- `Related ADR: ADR-c9d2f`
- `Related graph task: T-p5w7d`
- `Task: T-w8n4f`

## External References

- [FR-q6v8n](../../requirements/FR-q6v8n-channel-footprint-copy-and-help.md)
