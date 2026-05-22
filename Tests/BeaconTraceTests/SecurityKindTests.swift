import BeaconTraceCore
import Testing

@Suite("Security kind")
struct SecurityKindTests {
    @Test("Maps known display names to typed kinds")
    func mapsKnownDisplayNamesToTypedKinds() {
        let cases: [(String, SecurityKind)] = [
            ("Open", .open),
            ("Insecure legacy security", .insecureLegacySecurity),
            ("Enhanced Open", .owe),
            ("WPA-Personal", .wpaPersonal),
            ("WPA-Enterprise", .wpaEnterprise),
            ("WPA/WPA2-Personal", .wpaWpa2Personal),
            ("WPA/WPA2-Enterprise", .wpaWpa2Enterprise),
            ("WPA2-Personal", .wpa2Personal),
            ("WPA2/WPA3-Personal", .wpa2Wpa3Personal),
            ("WPA3-Personal", .wpa3Personal),
            ("WPA2-Enterprise", .wpa2Enterprise),
            ("WPA2/WPA3-Enterprise", .wpa2Wpa3Enterprise),
            ("WPA3-Enterprise", .wpa3Enterprise),
            ("WPA3-Enterprise 192-bit", .wpa3Enterprise192Bit),
            ("Enhanced Open Transition", .enhancedOpenTransition),
            ("Unsupported or unrecognized RSN", .unsupportedOrUnrecognizedRSN),
            ("Unknown", .unknown)
        ]

        for (displayName, kind) in cases {
            let security = SecurityInfo(
                displayName: displayName,
                hasWPAInformationElement: false,
                hasRSNInformationElement: displayName != "Open"
            )

            #expect(security.kind == kind)
            #expect(security.displayName == displayName)
        }
    }

    @Test("Preserves unknown legacy display names")
    func preservesUnknownLegacyDisplayNames() {
        let security = SecurityInfo(
            displayName: "Custom-Security",
            hasWPAInformationElement: false,
            hasRSNInformationElement: true
        )

        #expect(security.kind == .legacy("Custom-Security"))
        #expect(security.displayName == "Custom-Security")
    }

    @Test("Sorts known security kinds before legacy values")
    func sortsKnownSecurityKindsBeforeLegacyValues() {
        let kinds: [SecurityKind] = [
            .legacy("Legacy 2"),
            .wpa3Personal,
            .open,
            .unknown,
            .wpa2Personal,
            .legacy("Legacy 10"),
            .legacy("Legacy 1"),
            .owe
        ]

        #expect(kinds.sorted(by: SecurityKind.areInSortOrder) == [
            .open,
            .owe,
            .wpa2Personal,
            .wpa3Personal,
            .unknown,
            .legacy("Legacy 1"),
            .legacy("Legacy 2"),
            .legacy("Legacy 10")
        ])
    }
}
