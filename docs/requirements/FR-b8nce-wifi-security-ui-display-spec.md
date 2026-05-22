# Wi-Fi Security UI Display Specification

## Metadata

- **ID**: FR-b8nce
- **Type**: Functional Requirement
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: UI/i18n reviewer, security protocol reviewer, QA reviewer
- **Status**: Proposed
- **Date**: 2026-05-22

## Links

- **Analysis**: [AN-vnmz1](../analysis/AN-vnmz1-wifi-security-display-analysis.md)
- **Requirements**: [FR-amenh](FR-amenh-wifi-security-determination-spec.md), [NFR-uw2hu](NFR-uw2hu-security-parser-robustness-extensibility.md), [FR-cf9il](FR-cf9il-target-ui-analysis-surface.md)
- **Related ADRs**: [ADR-9ju7x](../adr/ADR-9ju7x-ie-primary-security-model.md), [ADR-esxfh](../adr/ADR-esxfh-native-analysis-surface-rendering.md)
- **Tasks**: [T-6f20k](../tasks/T-6f20k-wifi-security-display/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

BeaconTrace users need a short security label in the main network list and
enough detail to understand why that label was chosen. The UI must prefer
advertised security from parsed information elements while preserving the
CoreWLAN classification as a macOS summary.

## Functional Scope

BeaconTrace must provide:

1. Main security labels.
2. Safety badges.
3. Detail rows for AKM, ciphers, PMF, source, and macOS classification.
4. Difference display when advertised security and CoreWLAN classification do
   not match exactly.
5. Japanese and English UI copy.
6. Tooltips for nuanced states such as OWE, transition mode, PMF, and unknown
   selectors.
7. Accessibility strings that match visible semantics.

## Main Label Rules

The main label must be short. It must be derived from
`WiFiSecurityInfo.advertisedSecurity` when parsed IE evidence is valid.

Required English labels:

| Advertised security | Main label |
| --- | --- |
| Open | Open |
| WEP or privacy-only legacy | Insecure legacy security |
| WPA legacy Personal | WPA-Personal legacy |
| WPA legacy Enterprise | WPA-Enterprise legacy |
| WPA/WPA2 Personal legacy | WPA/WPA2-Personal legacy |
| WPA/WPA2 Enterprise legacy | WPA/WPA2-Enterprise legacy |
| WPA2 Personal | WPA2-Personal |
| WPA2 Enterprise | WPA2-Enterprise |
| WPA2/WPA3 Enterprise Transition | WPA2/WPA3-Enterprise |
| WPA2/WPA3 Personal Transition | WPA2/WPA3-Personal |
| WPA3 Personal | WPA3-Personal |
| WPA3 Enterprise | WPA3-Enterprise |
| WPA3 Enterprise 192-bit | WPA3-Enterprise 192-bit |
| OWE | Enhanced Open |
| OWE Transition | Enhanced Open Transition |
| Unsupported or unrecognized RSN | Unsupported or unrecognized RSN |
| Unknown | Unknown Security |

Japanese labels:

| English label | Japanese label |
| --- | --- |
| Open | オープン |
| Insecure legacy security | 安全ではないレガシーセキュリティ |
| WPA-Personal legacy | WPA-Personal（レガシー） |
| WPA-Enterprise legacy | WPA-Enterprise（レガシー） |
| WPA/WPA2-Personal legacy | WPA/WPA2-Personal（レガシー） |
| WPA/WPA2-Enterprise legacy | WPA/WPA2-Enterprise（レガシー） |
| WPA2-Personal | WPA2-Personal |
| WPA2-Enterprise | WPA2-Enterprise |
| WPA2/WPA3-Enterprise | WPA2/WPA3-Enterprise |
| WPA2/WPA3-Personal | WPA2/WPA3-Personal |
| WPA3-Personal | WPA3-Personal |
| WPA3-Enterprise | WPA3-Enterprise |
| WPA3-Enterprise 192-bit | WPA3-Enterprise 192-bit |
| Enhanced Open | Enhanced Open（暗号化あり・認証なし） |
| Enhanced Open Transition | Enhanced Open移行モード |
| Unsupported or unrecognized RSN | 未対応または未認識のRSN |
| Unknown Security | 不明なセキュリティ |

## Safety Badge Rules

| Evidence | Badge | Meaning |
| --- | --- | --- |
| Open | Insecure | No Wi-Fi link encryption is advertised. |
| WEP or privacy-only legacy | Insecure | WEP is obsolete and privacy-only legacy security is unsafe or unknown. |
| WPA legacy | Legacy | Legacy WPA should be avoided. |
| WPA/WPA2 mixed legacy | Legacy | Legacy WPA is also advertised; details must show whether TKIP is present. |
| TKIP in any mode | Legacy / weak | TKIP weakens the advertised security. |
| WPA2-Personal with CCMP | Standard | Common WPA2 Personal security. |
| WPA2/WPA3 Personal Transition | Compatibility mode | Allows older clients and may be weaker than WPA3-only. |
| WPA2/WPA3 Enterprise Transition | Compatibility mode | Allows legacy and WPA3 Enterprise clients; details must show AKM and PMF evidence. |
| WPA3-Personal | Strong | Modern personal security; PMF status shown in details. |
| WPA3-Enterprise | Strong | Modern enterprise security; details show AKM and PMF. |
| WPA3-Enterprise 192-bit | High security | 192-bit enterprise suite evidence is complete. |
| Enhanced Open | Encrypted, not authenticated | Traffic is encrypted but the network is not authenticated. |
| Unknown | Unknown | BeaconTrace cannot determine the security level. |

Japanese badge labels:

| English | Japanese |
| --- | --- |
| Insecure | 安全ではありません |
| Legacy | レガシー |
| Legacy / weak | レガシー / 弱い |
| Standard | 標準 |
| Compatibility mode | 互換モード |
| Strong | 強い |
| High security | 高セキュリティ |
| Encrypted, not authenticated | 暗号化あり・認証なし |
| Unknown | 不明 |

## Detail Row Requirements

Details must show these rows when data exists, and must show `Unknown` only
when the absence itself matters to the user or developer.

| English label | Japanese label | Value examples |
| --- | --- | --- |
| AKM | AKM | PSK, SAE, OWE, 802.1X-SHA256 |
| Pairwise cipher | ペアワイズ暗号 | CCMP-128, GCMP-256, TKIP |
| Group cipher | グループ暗号 | CCMP-128 |
| Group management cipher | グループ管理暗号 | BIP-CMAC-128, BIP-GMAC-256 |
| PMF | PMF | Required, Capable, Not capable, Unknown |
| Source | ソース | Beacon IE, Probe Response IE, CoreWLAN information elements, CoreWLAN fallback |
| CoreWLAN classification | CoreWLAN分類 | WPA3 Personal, OWE Transition |
| Advertised security | 広告セキュリティ | WPA2/WPA3-Personal, AKM PSK+SAE |
| Authentication | 認証 | Unauthenticated encryption |
| Password | パスワード | Not required |
| Unknown suite | 未認識のsuite | Newer or unsupported security detail found |
| Raw selector | 生のsuite selector | 00-0F-AC:24; developer detail or explicit expansion only |
| Warning | 警告 | Unusual 6 GHz security evidence |

BIP-CMAC-128 must be displayed only in the `Group management cipher` detail
row. If selector `00-0F-AC:6` is observed in a pairwise cipher or group cipher
field, normal table details must show an unsupported/unknown-suite warning
instead of a misleading pairwise or group cipher name. Expanded or developer
details may show the raw selector and role.

PMF value copy:

| English | Japanese |
| --- | --- |
| Required | 必須 |
| Capable | 対応 |
| Not capable | 非対応 |
| Unknown | 不明 |

## Detail Examples

### WPA2/WPA3-Personal Transition

Main:

```text
WPA2/WPA3-Personal
```

Details:

```text
Mode: Transition
AKM: PSK, SAE
Pairwise: CCMP-128
PMF: Capable, not required
Source: Beacon RSN IE
macOS: WPA3 Transition
```

### WPA3-Personal Only

Main:

```text
WPA3-Personal
```

Details:

```text
AKM: SAE
Pairwise: CCMP-128 or GCMP-256
PMF: Required
Source: Beacon RSN IE
macOS: WPA3 Personal
```

### Enhanced Open / OWE

Main:

```text
Enhanced Open
```

Details:

```text
AKM: OWE
Authentication: Unauthenticated encryption
Password: Not required
Source: Beacon RSN IE
macOS: OWE
```

### WPA3-Enterprise 192-bit

Main:

```text
WPA3-Enterprise 192-bit
```

Details:

```text
AKM: Suite-B-192 (00-0F-AC:12)
Pairwise: GCMP-256
Group cipher: GCMP-256
Group management: BIP-GMAC-256
PMF: Required
Source: Beacon RSN IE
macOS: WPA3 Enterprise
```

This example intentionally uses `00-0F-AC:12` for the 192-bit label. AKM
`00-0F-AC:13` alone must not produce this label unless a future
standards-backed FT 192-bit rule is explicitly added.

### Unknown AKM

Main:

```text
Unknown Security
```

Normal details:

```text
Unknown suite: Newer or unsupported security detail found
PMF: Required
Source: Beacon RSN IE
```

Expanded or developer details:

```text
AKM: Unknown 00-0F-AC:24
Pairwise: GCMP-256
PMF: Required
Source: Beacon RSN IE
Note: This may be a newer standard not represented by CoreWLAN.
```

Japanese implementations must localize labels such as `Mode`, `Source`,
`Authentication`, `Password`, and `Note`, while protocol values such as `SAE`,
`GCMP-256`, and raw suite selectors may remain technical tokens.
If BeaconTrace cannot prove Beacon or Probe Response provenance for the parsed
bytes, replace `Source: Beacon RSN IE` with `Source: CoreWLAN information
elements` or equivalent localized copy.

## Difference Display

When advertised security and CoreWLAN classification agree, the detail surface
may show a compact line:

```text
macOS: WPA3 Personal
```

When they differ, the detail surface must show both sides:

```text
Advertised: WPA2/WPA3-Personal, AKM PSK+SAE
macOS: WPA3 Transition
```

The normal network list must not over-warn for this difference. Use detail
rows, a disclosure area, or a tooltip unless the combination is also malformed
or security-relevant, such as 6 GHz Open or TKIP.

Any semantic information provided by a tooltip must also be available in a
focusable detail row, disclosure surface, inspector, or accessibility
description. Tooltips are supplemental, not the only path for keyboard-only or
screen-reader users.

When a concise note is useful, use:

| English | Japanese |
| --- | --- |
| macOS classification differs from advertised RSN details. | macOSの分類は広告されたRSN詳細と異なります。 |

Developer mode may expand the difference to include all parsed AKM suites,
ciphers, PMF bits, raw suite selectors, and every true CoreWLAN classification.
Developer mode must still respect privacy mode redaction.

## Tooltip Copy

Required English tooltips:

| State | Tooltip |
| --- | --- |
| Open | This BSS does not advertise Wi-Fi link encryption. |
| WEP | WEP is obsolete and can be broken; avoid using this network for sensitive activity. |
| WPA legacy | Legacy WPA is older security. Prefer WPA2 or WPA3 when available. |
| WPA2/WPA3 Personal Transition | This network supports WPA2 Personal clients and WPA3 Personal clients. Compatibility can be weaker than WPA3-only mode. |
| WPA2/WPA3 Enterprise Transition | This enterprise network advertises both legacy and WPA3 Enterprise AKM evidence. Compatibility can be weaker than WPA3 Enterprise-only mode. |
| WPA3 Personal | WPA3 Personal uses SAE. Check PMF details for whether management frame protection is required. |
| WPA3 Enterprise 192-bit | BeaconTrace found Suite-B-192 AKM 00-0F-AC:12, GCMP-256 pairwise and group ciphers, BIP-GMAC-256 group management cipher, and required PMF evidence for this label. |
| Enhanced Open | Enhanced Open encrypts Wi-Fi traffic but does not authenticate the network. |
| PMF required | Protected Management Frames are required by the advertised RSN details. |
| PMF capable | Protected Management Frames are supported but not required by the advertised RSN details. |
| PMF not advertised | BeaconTrace did not find Protected Management Frame support in the captured RSN details. |
| PMF unknown | BeaconTrace could not determine Protected Management Frame status from the captured evidence. |
| Unknown selector | BeaconTrace does not know this suite selector yet, so it is retained and available in expanded details instead of being discarded. |
| CoreWLAN difference | The AP advertisement and macOS summary use different levels of detail. This is not automatically an error. |
| Unsupported RSN | BeaconTrace parsed RSN information but does not recognize this combination yet. Raw suite selectors are available in expanded or developer details. |
| 6 GHz warning | This is unusual for 6 GHz based on the captured evidence. Check the source and parsed details before drawing conclusions. |

Required Japanese tooltips:

| State | Tooltip |
| --- | --- |
| Open | このBSSはWi-Fiリンク暗号化を広告していません。 |
| WEP | WEPは旧式で破られやすいため、機密性の高い通信には使用しないでください。 |
| WPA legacy | レガシーWPAは古いセキュリティ方式です。利用できる場合はWPA2またはWPA3を優先してください。 |
| WPA2/WPA3 Personal Transition | このネットワークはWPA2 PersonalクライアントとWPA3 Personalクライアントの両方に対応します。互換性重視のため、WPA3専用より弱くなる場合があります。 |
| WPA2/WPA3 Enterprise Transition | このEnterpriseネットワークはレガシーAKMとWPA3 Enterprise AKMの両方を広告しています。互換性重視のため、WPA3 Enterprise専用より弱くなる場合があります。 |
| WPA3 Personal | WPA3 PersonalはSAEを使用します。管理フレーム保護が必須かどうかはPMFの詳細を確認してください。 |
| WPA3 Enterprise 192-bit | この表示は、Suite-B-192 AKM 00-0F-AC:12、GCMP-256のペアワイズ暗号とグループ暗号、BIP-GMAC-256のグループ管理暗号、必須PMFの根拠が揃った場合にだけ使います。 |
| Enhanced Open | Enhanced OpenはWi-Fi通信を暗号化しますが、ネットワーク自体の認証は行いません。 |
| PMF required | 広告されたRSN詳細では管理フレーム保護が必須です。 |
| PMF capable | 広告されたRSN詳細では管理フレーム保護に対応していますが、必須ではありません。 |
| PMF not advertised | 取得できたRSN詳細では管理フレーム保護の対応を確認できません。 |
| PMF unknown | 取得できた根拠からは管理フレーム保護の状態を判定できません。 |
| Unknown selector | BeaconTraceがまだ知らないsuite selectorのため、破棄せず拡張詳細で確認できるように保持しています。 |
| CoreWLAN difference | APの広告情報とmacOSの要約分類は詳細度が異なる場合があります。これは自動的にエラーではありません。 |
| Unsupported RSN | BeaconTraceはRSN情報を解析できましたが、この組み合わせをまだ認識していません。生のsuite selectorは拡張詳細または開発者向け詳細で確認できます。 |
| 6 GHz warning | 取得できた根拠では6 GHzとしては珍しい組み合わせです。断定せず、ソースと解析詳細を確認してください。 |

## Accessibility Requirements

1. The main security label must be accessible without relying on badge color.
2. Badge meaning must be included in the accessibility value or detail label.
3. Difference details must identify source names: advertised security and macOS
   classification.
4. When raw selectors are shown in expanded or developer details, they must be
   read as raw values and not collapsed into only `Unknown`.
5. Every tooltip semantic must also be available through a keyboard-focusable
   detail/disclosure surface or accessibility description.
6. Table-row help and accessibility hints must not expose raw selector payloads
   by default. Multiple unknown-suite warnings that render to the same generic
   unsupported-detail line must be collapsed to one line while preserving
   distinct meaningful detail lines.
7. Privacy mode must not reveal redacted SSID, BSSID, OWE transition peer
   identifiers, source/detail rows, developer details, tooltips, or
   accessibility output.

## Localization Requirements

1. Add Japanese and English strings for every visible label, badge, detail row,
   warning, and tooltip in this requirement.
2. If `Localizable.xcstrings` is used, add symbol keys with `extractionState`
   set to `manual`.
3. Follow the existing `LocalizedStringResource` and `L10n` helper style unless
   localization generation is intentionally changed in a separate task.
4. Do not build UI strings by concatenating localized fragments when grammar or
   word order may differ between English and Japanese.

## Acceptance Criteria

1. Main labels use the required short names.
2. The main label prefers parsed advertised security over CoreWLAN summary when
   parsed data is valid.
3. Safety badges follow the table in this document.
4. Enhanced Open always explains encrypted but not authenticated.
5. Transition mode always explains compatibility tradeoffs in detail,
   focusable disclosure, or accessibility output; tooltip copy is supplemental.
6. Personal and Enterprise transition labels are distinguishable in display
   mapping and tests.
7. PMF required/capable/not advertised/unknown states are visible in details.
8. TKIP produces a legacy or weak badge/warning.
9. Unknown suite selectors appear as concise warnings in normal details and as
   raw OUI/type values in developer details or explicit expansion; repeated
   generic table accessibility warnings are deduplicated.
10. CoreWLAN agreement and difference states render with distinct detail copy.
11. 6 GHz warnings are non-absolute and source-backed.
12. English and Japanese localizations exist for labels, badges, warnings, and
    tooltips.
13. Accessibility output includes the same semantic distinctions as visible UI.
14. The detail examples in this document are representable by the display model.
15. Developer-mode difference output can show parsed RSN/WPA details and all
    CoreWLAN classifications without changing the main label.
16. Privacy mode redacts security-related peer identifiers across normal UI,
    developer detail, tooltips, and accessibility output.
17. Tooltip-only disclosure is not used for any security-critical meaning.

## Non-Goals

| Non-goal | Reason |
| --- | --- |
| Teaching all Wi-Fi security history | Tooltips should be concise and actionable. |
| Showing every detail in the table row | The row needs a short scannable label. |
| Using color alone for safety | Accessibility and screenshots require text labels. |
| Hiding CoreWLAN classifications | They are useful diagnostics even when not primary. |

## External References

- [FR-amenh](FR-amenh-wifi-security-determination-spec.md)
- Apple Developer Documentation: `CWNetwork` -
  https://developer.apple.com/documentation/corewlan/cwnetwork
