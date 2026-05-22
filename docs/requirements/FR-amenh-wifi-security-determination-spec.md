# Wi-Fi Security Determination Specification

## Metadata

- **ID**: FR-amenh
- **Type**: Functional Requirement
- **Owner**: BeaconTrace maintainers and implementation agents
- **Reviewers**: Security protocol reviewer, macOS API reviewer, QA and future-standards reviewer
- **Status**: Proposed
- **Date**: 2026-05-22

## Links

- **Analysis**: [AN-vnmz1](../analysis/AN-vnmz1-wifi-security-display-analysis.md)
- **Requirements**: [FR-b8nce](FR-b8nce-wifi-security-ui-display-spec.md), [NFR-uw2hu](NFR-uw2hu-security-parser-robustness-extensibility.md), [FR-5nsmh](FR-5nsmh-native-macos-wifi-analyzer-spec.md)
- **Related ADRs**: [ADR-9ju7x](../adr/ADR-9ju7x-ie-primary-security-model.md), [ADR-ifyc8](../adr/ADR-ifyc8-native-macos-wifi-analyzer-architecture.md)
- **Tasks**: [T-6f20k](../tasks/T-6f20k-wifi-security-display/design.md), [T-sec01](../tasks/T-sec01-security-kind-modeling/design.md)
- **Issue**: N/A - No issue linked
- **PR**: N/A - Not yet submitted

## Context

BeaconTrace must determine Wi-Fi security from both parsed information elements
and CoreWLAN classifications. Parsed Beacon or Probe Response information
elements are the primary source for advertised security details. CoreWLAN
security classifications are retained as macOS summary classifications and used
as fallback only when IE data is unavailable or cannot be parsed.

## Functional Scope

BeaconTrace must produce a `WiFiSecurityInfo` value for each scanned BSS. The
value must preserve raw evidence, normalized classifications, source priority,
warnings, and display-ready derived fields.

The requirement covers:

1. RSN IE extraction.
2. WPA vendor IE extraction.
3. OWE and Enhanced Open detection.
4. WPA3 Personal detection.
5. WPA3 Enterprise and WPA3 Enterprise 192-bit detection.
6. Wi-Fi 7 security extension preservation.
7. CoreWLAN classification capture.
8. Merge and fallback behavior across sources.
9. Unknown suite selector preservation.
10. Deterministic warnings for inconsistent or incomplete evidence.

## Required Data Model

The implementation must provide a Swift-native model equivalent to this shape.
Names may change to match project style, but the semantics must be preserved.

```swift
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
    public var displayTitle: String
    public var displaySubtitle: String?
    public var detailLines: [String]
    public var sourcePriority: [SecurityDataSource]
}

public enum SecurityDataSource: Equatable, Sendable {
    case parsedBeaconIE
    case parsedProbeResponseIE
    case coreWLANInformationElements
    case coreWLAN
    case derived
}
```

If CoreWLAN currently exposes only one IE blob through `CWNetwork`, the scanner
must use `.coreWLANInformationElements` unless the service boundary can prove
that the bytes came specifically from a Beacon or Probe Response. The model
must still be ready for separate Beacon and Probe Response sources.
The `Set` of CoreWLAN classifications must be rendered in a deterministic order
when displayed, filtered, or serialized in tests.

`RawSuiteSelector` identity must be the raw OUI, suite type, and selector role.
Recognized names are derived through a mapping layer and must not participate in
hashing or equality. Adding a future display name for an existing raw selector
must not change de-duplication, fixture comparisons, or saved fixture shape.

## CoreWLAN Classification Requirements

CoreWLAN must be treated as a coarse macOS classification, not as the single
source of truth.

BeaconTrace must capture all supported classifications that CoreWLAN can report
through the local SDK, including:

1. Open / none.
2. WEP and Dynamic WEP.
3. WPA Personal, WPA Personal Mixed, and generic Personal.
4. WPA2 Personal.
5. WPA Enterprise, WPA Enterprise Mixed, and generic Enterprise.
6. WPA2 Enterprise.
7. WPA3 Personal.
8. WPA3 Enterprise.
9. WPA3 Transition.
10. OWE.
11. OWE Transition.
12. Unknown.
13. Unknown raw value when converting from a CoreWLAN value with a raw integer
    that the current app does not know.

`supportsSecurity(_:)` may be true for more than one value. BeaconTrace must
therefore store a collection of CoreWLAN classifications and may derive a
compact `macOS classification` display string from that collection.

CoreWLAN `supportsSecurity(_:)` does not enumerate future SDK cases that
BeaconTrace does not query. Future extensibility therefore means:

1. Known SDK cases are converted without crashing and use `@unknown default` or
   an equivalent raw-value wrapper at conversion boundaries.
2. Newly available SDK cases must be added to the explicit query list when the
   project adopts a newer SDK.
3. If an API such as a connected-interface security value exposes an unrecognized
   raw value, store it as an unknown raw CoreWLAN classification.

## RSN IE Extraction

For each RSN IE, BeaconTrace must extract:

1. Version.
2. Group data cipher suite.
3. Pairwise cipher suite count and selectors.
4. AKM suite count and selectors.
5. RSN capabilities as raw bits.
6. PMF capable (`MFPC`) from RSN capabilities.
7. PMF required (`MFPR`) from RSN capabilities.
8. Group management cipher suite when present.
9. Extension data needed for future RSNXE or RSN Override support when present.
10. Raw extension evidence for RSNXE, RSN Override, and MLO-related elements
    even before BeaconTrace has first-class labels for them.

The parser must keep recognized suite names and raw suite selectors together.
Unknown suites must be shown as OUI plus suite type, for example
`00-0F-AC:24`, rather than being discarded.

Cipher suite names are role-sensitive. A selector type that is recognized in
one RSN field must not automatically be treated as recognized in every cipher
field. In particular, `00-0F-AC:6` is `BIP-CMAC-128` only when it appears as
the group management cipher selector. If the same selector appears as a
pairwise cipher or group cipher, BeaconTrace must preserve it as an unknown raw
selector for that role and must not display `Pairwise: BIP-CMAC-128` or
`Group cipher: BIP-CMAC-128`.

## WPA Vendor IE Extraction

For each WPA vendor IE, BeaconTrace must detect the Microsoft WPA OUI/type and
extract:

1. WPA/WPA1 version.
2. Multicast/group cipher.
3. Unicast/pairwise ciphers.
4. AKM suites such as PSK and 802.1X.
5. TKIP and CCMP presence.
6. Unknown selectors as raw OUI/type values.

WPA vendor IE without RSN IE must classify as WPA legacy. WPA vendor IE with
RSN IE must be treated as a mixed or transition advertisement according to the
combined AKM and cipher evidence.

## Required Determination Rules

Rules must be evaluated from parsed IE evidence first. CoreWLAN is used only as
additional classification or fallback when parsed data is unavailable or
malformed.

Apply explicit relationship evidence and malformed-source checks before generic
Open or insecure-legacy fallbacks. OWE Transition evidence overrides a generic
Open fallback for a linked Open BSS. A malformed RSN or WPA IE must not become
Open unless source evidence, including the Privacy bit when available, proves
that Open is the best remaining classification.

| Evidence | Advertised security |
| --- | --- |
| OWE transition evidence links Open and OWE BSSs | Enhanced Open Transition |
| No RSN IE, no WPA vendor IE, privacy bit false | Open |
| No RSN IE, no WPA vendor IE, privacy bit true | Insecure legacy security; WEP only when another source specifically proves WEP |
| WPA vendor IE present, no RSN IE | WPA-Personal legacy or WPA-Enterprise legacy from WPA AKM |
| WPA vendor IE and RSN IE both present | Mixed WPA/RSN advertisement classified from combined AKM and cipher evidence, with TKIP or legacy WPA warnings when present |
| WPA vendor IE PSK/TKIP plus RSN PSK/CCMP | WPA/WPA2-Personal legacy, Legacy or Legacy / weak badge |
| WPA vendor IE 802.1X/TKIP plus RSN 802.1X/CCMP | WPA/WPA2-Enterprise legacy, Legacy or Legacy / weak badge |
| WPA vendor IE plus RSN PSK+SAE, MFPC true, MFPR false | WPA2/WPA3-Personal Transition with legacy WPA vendor warning; TKIP makes the badge Legacy / weak |
| WPA vendor IE plus RSN PSK+SAE with inconsistent PMF | Unsupported or inconsistent transition with legacy WPA vendor warning |
| RSN IE with PSK only | WPA2-Personal |
| RSN IE with PSK and SAE, MFPC true, MFPR false | WPA2/WPA3-Personal Transition |
| RSN IE with PSK and SAE but PMF is inconsistent | Unsupported or inconsistent transition with warning |
| RSN IE with SAE only, MFPC true, MFPR true | WPA3-Personal |
| RSN IE with SAE only but PMF is not required | Unsupported or inconsistent RSN with prominent PMF warning |
| RSN IE with OWE-only AKM and consistent cipher evidence | Enhanced Open / OWE |
| RSN IE with OWE mixed with PSK, SAE, or 802.1X without explicit transition evidence | Unsupported or inconsistent RSN |
| RSN IE with legacy 802.1X and WPA3 Enterprise AKM, MFPC true, MFPR false | WPA2/WPA3-Enterprise Transition |
| RSN IE with 802.1X-family AKM | WPA2/WPA3-Enterprise, refined by AKM, cipher, and PMF |
| Suite-B-192 AKM plus exact 192-bit cipher, group cipher, group management cipher, and PMF evidence | WPA3-Enterprise 192-bit |
| Recognized RSN IE with unsupported combination | Unsupported or unrecognized RSN |
| Unknown AKM or cipher only | Unknown Security with raw selector detail |
| Known label plus unknown selector in a role that does not affect the chosen label | Base label with visible unknown-suite warning |
| Known label plus unknown selector in a required role for that label | Unsupported or unrecognized RSN |

## WPA3 Personal Rules

BeaconTrace must distinguish:

1. SAE-only with MFPC true and MFPR true as `WPA3-Personal`.
2. PSK+SAE with MFPC true and MFPR false as `WPA2/WPA3-Personal`.
3. SAE with PMF required as `WPA3-Personal, PMF required` in details.
4. SAE-only without required PMF as unsupported or inconsistent RSN with a
   prominent PMF warning, not as a normal WPA3-Personal label.
5. SAE-EXT-KEY and FT-SAE-EXT-KEY as named AKM suites when recognized and raw
   suite selectors when not yet first-class.
6. H2E evidence when available through extension elements. If not available,
   the UI must not claim H2E status.

## WPA3 Enterprise Rules

BeaconTrace must distinguish:

1. 802.1X from 802.1X-SHA256 and 802.1X-SHA384 where selectors expose it.
2. WPA2-Enterprise from WPA3-Enterprise using AKM, PMF, and cipher evidence.
3. WPA2/WPA3-Enterprise Transition when legacy 802.1X AKM and WPA3 Enterprise
   AKM are both advertised with MFPC true and MFPR false.
4. WPA3-Enterprise only when WPA3 Enterprise AKM evidence is not mixed with
   legacy 802.1X transition evidence and PMF requirements are consistent.
5. Suite-B and Suite-B-192 variants.
6. WPA3-Enterprise 192-bit only when RSN evidence includes Suite-B-192 AKM
   `00-0F-AC:12`, pairwise GCMP-256 `00-0F-AC:9`, group GCMP-256
   `00-0F-AC:9`, group management BIP-GMAC-256 `00-0F-AC:12`, MFPC true, and
   MFPR true.
   This specification treats `00-0F-AC:12` as the canonical 192-bit AKM
   selector for the BeaconTrace label.
7. AKM `00-0F-AC:13` must not produce the 192-bit label by itself unless a
   future standards-backed FT 192-bit rule is explicitly added and tested.
8. Any lower-strength, missing, mixed, or mismatched 192-bit component as an
   incomplete 192-bit candidate with warning, not as the 192-bit label.
9. Cipher mismatch or missing group management cipher as a warning, not as a
   silent downgrade.

## OWE and Enhanced Open Rules

BeaconTrace must classify OWE AKM as `Enhanced Open` only when OWE is the only
AKM for the RSN and cipher evidence is internally consistent. PMF state must be
recorded for OWE. Missing or unknown PMF does not change the main Enhanced Open
label outside 6 GHz, but it must appear in details; on 6 GHz, missing MFPR is an
unusual-security warning. Mixed OWE with PSK, SAE, or 802.1X must be treated as
unsupported or inconsistent unless explicit OWE Transition relationship evidence
explains the combination.

If OWE Transition evidence links an Open BSS and an OWE BSS, BeaconTrace must
classify the relevant display as `Enhanced Open Transition` and expose the
relationship in details. If only one side is visible, show available evidence
and avoid inventing the missing peer.

Enhanced Open must never be labeled as authenticated. It is encrypted but not
authenticated.

## 6 GHz Rules

When the BSS band is 6 GHz, BeaconTrace must treat these as warning candidates:

1. Open.
2. WEP.
3. WPA legacy.
4. WPA2-only Personal or Enterprise.
5. WPA2/WPA3 transition.
6. OWE Transition.
7. PMF not required for a security mode that normally requires it.

Warnings must not state that the AP is invalid. The message must explain that
BeaconTrace observed an unusual or inconsistent combination for 6 GHz and show
the source and evidence.

## Wi-Fi 7 and Future Suite Rules

BeaconTrace must recognize or preserve:

1. SAE-EXT-KEY AKM selector type 24.
2. FT-SAE-EXT-KEY AKM selector type 25.
3. GCMP-256 cipher selectors.
4. BIP-CMAC-128 group management cipher selector type 6.
5. BIP-GMAC-256 group management cipher selector type 12.
6. RSNXE / RSN Extension evidence.
7. RSN Override evidence.
8. MLO-related security evidence when it becomes available in parsed elements.

When a selector is not recognized by the current app version, the raw selector
must remain visible in developer details and test fixtures.

## Merge and Fallback Policy

BeaconTrace must merge sources in this order:

1. Parsed Beacon IE when available and valid.
2. Parsed Probe Response IE when available and valid.
3. CoreWLAN classification when no parseable IE evidence exists.
4. Derived `Unknown Security` when neither parsed IE nor CoreWLAN evidence is
   sufficient.

When parsed advertised security and CoreWLAN classification differ, BeaconTrace
must keep both:

```text
Advertised: WPA2/WPA3-Personal, AKM PSK+SAE
macOS: WPA3 Transition
```

The difference must not be treated as a hard error unless parser validation
also finds malformed input.

If a user-facing note is needed, use this wording or an equivalent localized
message:

```text
macOS classification differs from advertised RSN details.
```

Developer mode may show the exact parsed RSN/WPA fields, raw suite selectors,
CoreWLAN classifications, and source-priority path used to derive the final
label.

## Acceptance Criteria

1. `WiFiSecurityInfo` or an equivalent model preserves all required RSN fields.
2. WPA vendor IE parsing extracts ciphers and AKM suites rather than only a
   boolean WPA flag.
3. CoreWLAN classifications are stored as a collection and can represent
   multiple true `supportsSecurity(_:)` results.
4. Parsed IE data is the primary display source when valid.
5. CoreWLAN is used as fallback only when IE data is missing or malformed.
6. PMF capable and PMF required are derived from RSN capabilities.
7. Group management cipher is parsed when present.
8. Unknown AKM, pairwise cipher, group cipher, and group management cipher
   selectors are preserved with OUI and suite type.
9. BIP-CMAC-128 selector type 6 is recognized only as a group management
   cipher; pairwise or group cipher occurrences remain unknown raw selectors
   with warnings.
10. Raw extension evidence is retained for RSNXE, RSN Override, and MLO-related
   elements.
11. WPA3-Personal requires SAE-only with MFPC and MFPR consistency.
12. WPA2/WPA3-Personal transition requires PSK+SAE with transition PMF
    consistency.
13. OWE requires OWE-only RSN unless explicit OWE Transition relationship
    evidence exists.
14. OWE PMF state is visible, and 6 GHz OWE without MFPR produces a warning.
15. WPA vendor IE plus RSN IE mixed advertisements are covered by combined
    evidence rules, representative labels, badges, warnings, and tests.
16. WPA2/WPA3-Enterprise transition is distinguishable from normal
    WPA3-Enterprise.
17. WPA3 Enterprise 192-bit is emitted only for mutually consistent AKM, cipher,
    group cipher, group management cipher, and PMF evidence.
18. 6 GHz warnings are evidence-based and non-absolute.
19. OWE is described as encrypted but not authenticated.
20. Transition modes are explicitly marked as compatibility modes.
21. Malformed IE data yields warnings or unknown results, never crashes.
22. Unsupported but parseable RSN combinations are distinguishable from
    malformed data.
23. Unit tests cover every rule table row in this document.

## Non-Goals

| Non-goal | Reason |
| --- | --- |
| Determining passphrase strength | Beacon and CoreWLAN data do not expose the credential. |
| Certifying AP standards compliance | BeaconTrace reports observed evidence and warnings, not formal certification. |
| Connecting to or changing Wi-Fi networks | BeaconTrace remains an analyzer. |
| Full packet capture | The current feature is scoped to scan result IEs exposed to the app. |

## External References

- Local macOS SDK: `CoreWLANTypes.h` `CWSecurity` enum.
- Local macOS SDK: `CWNetwork.h` `informationElementData` and
  `supportsSecurity(_:)`.
- Apple Developer Documentation: `CWSecurity` -
  https://developer.apple.com/documentation/corewlan/cwsecurity
- IEEE SA: IEEE Std 802.11-2020 -
  https://standards.ieee.org/ieee/802.11/7028/
- Wi-Fi Alliance: WPA3 Specification v3.4, WPA3-Enterprise 192-bit mode -
  https://device.report/m/e25f59d0ecfe79a756e2baf504b39205b01de76ee96b32154a6700cbd6998047.pdf
- Apple Developer Documentation: `CWNetwork` -
  https://developer.apple.com/documentation/corewlan/cwnetwork
