# Channel Footprint Copy and Help

## Metadata

- **ID**: FR-q6v8n
- **Type**: Functional Requirement
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Pending adversarial review
- **Status**: Proposed
- **Date**: 2026-05-20

## Links

- **Analysis**: [AN-z3k9m](../analysis/AN-z3k9m-channel-footprint-language-analysis.md), [AN-h8q4v](../analysis/AN-h8q4v-advertised-channel-footprint-graph-analysis.md)
- **Requirements**: [FR-b2x9k](FR-b2x9k-advertised-channel-footprint-graph.md), [FR-cf9il](FR-cf9il-target-ui-analysis-surface.md)
- **Related ADRs**: [ADR-c9d2f](../adr/ADR-c9d2f-non-spectrum-footprint-language.md), [ADR-r6m3q](../adr/ADR-r6m3q-advertised-footprint-rendering-semantics.md)
- **Tasks**: [T-w8n4f](../tasks/T-w8n4f-channel-footprint-copy-and-help/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

The channel-footprint graph combines advertised channel width with RSSI. Users
can easily misread this as live spectrum, traffic, utilization, or congestion if
the UI copy is loose. BeaconTrace must provide localized wording that explains
the graph accurately without overwhelming the dashboard.

## Source Prompt Trace

- **Source prompt ID**: `prompt-2026-05-20-channel-footprint-copy-help`
- **Source**: User-provided prompt in this Codex work session.
- **Prompt family**: UI/UX copy, tooltips, and help.
- **Companion prompt family**: Graph implementation behavior in
  [FR-b2x9k](FR-b2x9k-advertised-channel-footprint-graph.md).

## Functional Scope

BeaconTrace must provide:

1. Japanese and English graph titles.
2. Japanese and English axis labels.
3. Japanese and English tooltip labels and values.
4. Japanese and English inline note text.
5. Japanese and English help text.
6. A beginner explanation.
7. A technical explanation.
8. Specific explanations for primary channel, channel utilization, and 2.4 GHz
   overlap.
9. String catalog keys with manual extraction state for all user-facing copy.

## Required Copy

### Graph Titles

Preferred:

| English | Japanese |
| --- | --- |
| Channel Footprint | チャネルフットプリント |
| Channel Width and Signal Strength | チャネル幅と信号強度 |

Allowed alternatives:

| English | Japanese |
| --- | --- |
| Advertised Channel Width | 広告チャネル幅 |
| BSS Channel Footprint | BSSチャネルフットプリント |
| AP Channel Width | AP別チャネル幅 |

Do not use:

1. Channel Occupancy.
2. チャネル占有率.
3. チャンネル占有状況.
4. Congestion.
5. Traffic.

### Axis Labels

| Axis | English | Japanese |
| --- | --- | --- |
| X-axis | Channel | チャネル |
| Alternate X-axis | Wi-Fi Channel | Wi-Fiチャネル |
| Y-axis | RSSI dBm | RSSI dBm |
| Alternate Y-axis | Signal Strength dBm | 信号強度 dBm |

### Inline Note

English:

> Advertised channel footprint, not a live spectrum view.

Japanese:

> 広告されたチャネル範囲の模式図です。実測スペクトラムではありません。

### Beginner Short Explanation

English:

> Wider shapes mean the AP advertises a wider Wi-Fi channel. Taller shapes mean
> the latest scan reported a stronger signal. This does not show traffic
> volume.

Japanese:

> 横に広いほど、そのAPが広いWi-Fiチャネル幅を通知しています。高いほど、直近のスキャンで報告された信号が強いことを示します。通信量を表すグラフではありません。

### Help Explanation

English:

> This chart shows the advertised channel width of nearby Wi-Fi BSSs together
> with the received signal strength reported by the latest scan. The horizontal axis
> shows Wi-Fi channels, and the vertical axis shows RSSI in dBm. The width of
> each shape represents the frequency range advertised by the BSS. This is not a
> measured spectrum view and does not mean that the AP is continuously
> transmitting across the entire width.

Japanese:

> このグラフは、周辺のWi-Fi AP/BSSが広告しているチャネル幅と、直近のスキャンで報告された信号強度RSSIを表示します。横軸はチャネル、縦軸はRSSI dBmです。図形の幅は、そのBSSが使用可能として通知している周波数範囲を表します。これは実測スペクトラムではなく、APが常にその幅全体で送信しているという意味ではありません。

### Primary Channel Explanation

English:

> The primary channel is the 20 MHz channel used as the base channel within a
> wider channel. It is used for discovery and compatibility. In 80 MHz or
> 160 MHz BSSs, the primary channel center and the center of the full wide
> channel may differ.

Japanese:

> プライマリチャネルは、広いチャネル幅の中で基準になる20 MHzチャネルです。APの発見や互換性のために使われます。80 MHzや160 MHzのBSSでは、プライマリチャネルの中心と、広いチャネル全体の中心が異なる場合があります。

### Channel Utilization Difference

English:

> RSSI is signal strength. Channel utilization indicates how busy a channel is
> over time. The height of this chart represents RSSI, not traffic volume or
> utilization.

Japanese:

> RSSIは信号の強さです。チャネル使用率は、そのチャネルが時間の中でどれだけ使用中だったかを示す値です。このグラフの高さはRSSIであり、通信量や使用率ではありません。

### 2.4 GHz Explanation

English:

> The 2.4 GHz band usually reaches farther, but it has limited channel space and
> overlaps more easily with nearby APs. Adjacent channels overlap significantly,
> so both the number of APs and their overlap matter.

Japanese:

> 2.4 GHz帯は遠くまで届きやすい一方で、使えるチャネルの幅が狭く、近隣APと重なりやすい帯域です。隣接チャネルは大きく重なるため、AP数だけでなく重なり方にも注意が必要です。

### Technical Explanation

English:

> BeaconTrace positions each shape by MHz frequency, even when the axis is
> labeled with channel numbers. The graph unit is a BSS, usually identified by
> BSSID, because multiple APs can share the same SSID. For wide channels, the
> primary 20 MHz channel and the center of the full wide channel can be
> different. Non-contiguous operation is shown as separate segments, and known
> punctured 20 MHz subchannels are shown as unavailable portions. When CoreWLAN
> or parsed information elements do not expose a value, BeaconTrace shows it as
> unknown instead of guessing.

Japanese:

> BeaconTraceは、軸にチャネル番号を表示している場合でも、図形の位置をMHz単位の周波数で計算します。描画単位はBSSで、通常はBSSIDで識別します。同じSSIDを複数のAPが共有することがあるためです。広いチャネルでは、プライマリ20 MHzチャネルの中心と、チャネル全体の中心が異なる場合があります。80+80 MHzのような非連続チャネルは別々のセグメントとして表示し、パンクチャリングが分かる場合は使われない20 MHz部分として表示します。CoreWLANや解析できた情報要素から値が分からない場合、BeaconTraceは推測せず不明として表示します。

## Tooltip Requirements

Each graph entity detail must include:

| English label | Japanese label |
| --- | --- |
| SSID | SSID |
| BSSID | BSSID |
| Band | 帯域 |
| Primary channel | プライマリチャネル |
| Primary center frequency | プライマリ中心周波数 |
| Advertised channel width | 広告チャネル幅 |
| Wide channel center frequency | 広帯域チャネル中心周波数 |
| RSSI | RSSI |
| Security | セキュリティ |
| Data source | データソース |
| Uncertainty | 不確実性 |
| Note | 注記 |

Required note value:

English:

> Advertised channel footprint, not live spectrum.

Japanese:

> 広告されたチャネルフットプリントであり、ライブスペクトラムではありません。

### Uncertainty Labels

| English value | Japanese value |
| --- | --- |
| No uncertainty | 不確実な点はありません |
| Unknown width | チャネル幅不明 |
| Unknown band | 帯域不明 |
| Invalid primary channel | 無効なプライマリチャネル |
| Ambiguous wide-channel center | 広帯域チャネル中心が不確定 |
| Not exposed by API | APIでは取得不可 |

## Acceptance Criteria

1. The graph title no longer uses "Channel Occupancy" or Japanese occupancy
   wording.
2. Japanese and English localizations exist for all required titles, axis
   labels, notes, tooltips, beginner help, and technical help.
3. The graph has a visible or discoverable note that it is not live spectrum.
4. Tooltip/details include all required labels and the advertised-footprint
   note.
5. RSSI copy consistently says signal strength, not traffic or utilization.
6. Channel utilization copy says it is a separate busy-time metric.
7. Primary channel copy explains the difference between primary center and full
   wide-channel center.
8. 2.4 GHz help explains overlap without implying channel 1 through channel 13
   are independent equal slots.
9. Accessibility labels and values use the same safe terminology as visible UI.
10. Privacy mode does not expose raw SSID or BSSID in any new copy surface.
11. Localization tests prove no placeholder keys leak into English or Japanese
    output.
12. Search or filter behavior that matches user-entered text continues to use
    localized-standard matching if this implementation changes search or
    filter behavior; otherwise this criterion is not applicable.
13. Tooltip/details include localized uncertainty labels and values for every
    graph uncertainty state.

## Non-Goals

| Non-goal | Reason |
| --- | --- |
| Explaining the full 802.11 standard | Help should be accurate but not a standards tutorial. |
| Translating every existing app string | This requirement is scoped to channel-footprint graph copy. |
| Adding congestion scoring | The graph copy explicitly avoids claiming congestion. |
| Replacing the graph renderer | Rendering is covered by FR-b2x9k and T-p5w7d. |

## Implementation Notes

- Use symbol keys in `Localizable.xcstrings` with `extractionState` set to
  `manual`.
- Prefer concise visible labels and longer help text in a popover or help
  panel.
- Keep BSS/BSSID terms in technical details and AP/network terms in beginner
  copy.
- Decide "チャネル" versus "チャンネル" once during implementation and apply it
  consistently for this graph.
- Follow the existing SwiftPM localization pattern: add manual
  `Localizable.xcstrings` keys and update the hand-written
  `LocalizedStringResource` / `L10n` accessors as needed. Do not assume Xcode
  generated string-symbol accessors are already available.

## External References

- Apple Developer Documentation: `CWNetwork` -
  https://developer.apple.com/documentation/corewlan/cwnetwork
- Apple Developer Documentation: `CWChannelWidth` -
  https://developer.apple.com/documentation/corewlan/cwchannelwidth
