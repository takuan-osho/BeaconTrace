@testable import BeaconTraceFeature
import BeaconTraceCore
import CoreWLAN
import Foundation
import Testing

@Suite("CoreWLAN scanner")
struct CoreWLANScannerTests {
    @Test(
        "Maps CoreWLAN supported security values",
        arguments: [
            (CWSecurity.none, CoreWlanSecurityClassification.open),
            (.WEP, .wep),
            (.wpaPersonal, .wpaPersonal),
            (.wpaPersonalMixed, .wpaPersonalMixed),
            (.wpa2Personal, .wpa2Personal),
            (.wpaEnterprise, .wpaEnterprise),
            (.wpaEnterpriseMixed, .wpaEnterpriseMixed),
            (.wpa2Enterprise, .wpa2Enterprise),
            (.wpa3Personal, .wpa3Personal),
            (.wpa3Enterprise, .wpa3Enterprise),
            (.wpa3Transition, .wpa3Transition),
            (.OWE, .owe),
            (.oweTransition, .oweTransition)
        ]
    )
    func mapsCoreWLANSupportedSecurityValues(
        security: CWSecurity,
        classification: CoreWlanSecurityClassification
    ) {
        let classifications = CoreWLANScanner.coreWLANClassifications { candidate in
            candidate == security
        }

        #expect(classifications == [classification])
    }

    @Test("Maps missing CoreWLAN security values to unknown")
    func mapsMissingCoreWLANSecurityValuesToUnknown() {
        let classifications = CoreWLANScanner.coreWLANClassifications { _ in false }

        #expect(classifications == [.unknown])
    }

    @Test("Deduplicates repeated BSSIDs and keeps the most useful row")
    func deduplicatesRepeatedBSSIDs() {
        let bssid = BSSID("aa:bb:cc:dd:ee:ff")
        let networks = [
            network(ssid: nil, bssid: bssid, rssi: -55),
            network(ssid: "Named", bssid: bssid, rssi: -65),
            network(ssid: nil, bssid: bssid, rssi: -45),
            network(ssid: "Other", bssid: BSSID("00:11:22:33:44:55"), rssi: -70)
        ]

        let deduplicated = CoreWLANScanner.deduplicatedNetworks(from: networks)
            .sorted { first, second in first.id.value < second.id.value }

        #expect(deduplicated.count == 2)
        #expect(deduplicated[0].ssid == "Other")
        #expect(deduplicated[1].ssid == "Named")
    }

    @Test("Deduplication prefers connected networks")
    func deduplicationPrefersConnectedNetworks() {
        let bssid = BSSID("aa:bb:cc:dd:ee:ff")
        let networks = [
            network(ssid: "Disconnected", bssid: bssid, rssi: -45),
            network(ssid: "Connected", bssid: bssid, rssi: -70, isConnected: true)
        ]

        let deduplicated = CoreWLANScanner.deduplicatedNetworks(from: networks)

        #expect(deduplicated.count == 1)
        #expect(deduplicated[0].ssid == "Connected")
    }

    @Test("Display sorted networks are stable across input order")
    func displaySortedNetworksAreStableAcrossInputOrder() {
        let networks = [
            network(ssid: "Legacy 10", bssid: BSSID("aa:bb:cc:dd:ee:10"), rssi: -50),
            network(ssid: "Legacy 2", bssid: BSSID("aa:bb:cc:dd:ee:02"), rssi: -50),
            network(ssid: "Legacy 1", bssid: BSSID("aa:bb:cc:dd:ee:01"), rssi: -50)
        ]

        let ordered = CoreWLANScanner.deduplicatedAndDisplaySortedNetworks(from: networks).map(\.id)
        let reverseOrdered = CoreWLANScanner.deduplicatedAndDisplaySortedNetworks(from: networks.reversed()).map(\.id)

        #expect(ordered == reverseOrdered)
        #expect(ordered == [
            NetworkObservationID(ssid: "Legacy 1", bssid: BSSID("aa:bb:cc:dd:ee:01")),
            NetworkObservationID(ssid: "Legacy 2", bssid: BSSID("aa:bb:cc:dd:ee:02")),
            NetworkObservationID(ssid: "Legacy 10", bssid: BSSID("aa:bb:cc:dd:ee:10"))
        ])
    }

    @Test("Display sorting keeps RSSI as the primary priority")
    func displaySortingKeepsRSSIAsPrimaryPriority() {
        let networks = [
            network(ssid: "Connected-Weaker", bssid: BSSID("aa:bb:cc:dd:ee:01"), rssi: -70, isConnected: true),
            network(ssid: nil, bssid: BSSID("aa:bb:cc:dd:ee:02"), rssi: -45)
        ]

        let ordered = CoreWLANScanner.deduplicatedAndDisplaySortedNetworks(from: networks)

        #expect(ordered.first?.rssi == -45)
    }

    @Test("Deduplication tie-breaks duplicate rows deterministically")
    func deduplicationTieBreaksDuplicateRowsDeterministically() {
        let bssid = BSSID("aa:bb:cc:dd:ee:ff")
        let twoPointFour = network(ssid: "Same", bssid: bssid, rssi: -50, channel: 6, band: .twoPointFourGHz)
        let five = network(ssid: "Same", bssid: bssid, rssi: -50, channel: 36, band: .fiveGHz)

        expectDeduplicates([five, twoPointFour], to: twoPointFour)
    }

    @Test("Deduplication tie-breaks same-band duplicates by lower channel")
    func deduplicationTieBreaksSameBandDuplicatesByLowerChannel() {
        let bssid = BSSID("aa:bb:cc:dd:ee:ff")
        let lowerChannel = network(ssid: "Same", bssid: bssid, rssi: -50, channel: 1)
        let higherChannel = network(ssid: "Same", bssid: bssid, rssi: -50, channel: 6)

        expectDeduplicates([higherChannel, lowerChannel], to: lowerChannel)
    }

    @Test("Deduplication tie-breaks same-channel duplicates by wider known width")
    func deduplicationTieBreaksSameChannelDuplicatesByWiderKnownWidth() {
        let bssid = BSSID("aa:bb:cc:dd:ee:ff")
        let narrow = network(ssid: "Same", bssid: bssid, rssi: -50, channel: 6, widthMHz: 20)
        let wide = network(ssid: "Same", bssid: bssid, rssi: -50, channel: 6, widthMHz: 40)

        expectDeduplicates([narrow, wide], to: wide)
    }

    @Test("Deduplication tie-breaks same-channel-width duplicates by security")
    func deduplicationTieBreaksSameChannelWidthDuplicatesBySecurity() {
        let bssid = BSSID("aa:bb:cc:dd:ee:ff")
        let open = network(ssid: "Same", bssid: bssid, rssi: -50, channel: 6, security: .open)
        let wpa2 = network(ssid: "Same", bssid: bssid, rssi: -50, channel: 6, security: .wpa2Personal)

        expectDeduplicates([wpa2, open], to: open)
    }

    private func expectDeduplicates(
        _ networks: [WiFiNetwork],
        to expected: WiFiNetwork,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        let ordered = CoreWLANScanner.deduplicatedNetworks(from: networks)
        let reverseOrdered = CoreWLANScanner.deduplicatedNetworks(from: networks.reversed())

        #expect(ordered.count == 1)
        #expect(reverseOrdered.count == 1)
        #expect(ordered[0].channel == expected.channel, sourceLocation: sourceLocation)
        #expect(reverseOrdered[0].channel == expected.channel, sourceLocation: sourceLocation)
        #expect(ordered[0].security.kind == expected.security.kind, sourceLocation: sourceLocation)
        #expect(reverseOrdered[0].security.kind == expected.security.kind, sourceLocation: sourceLocation)
    }

    private func network(
        ssid: String?,
        bssid: BSSID?,
        rssi: Int,
        isConnected: Bool = false,
        channel: Int = 1,
        band: WiFiBand = .twoPointFourGHz,
        widthMHz: Int? = 20,
        security: SecurityKind = .wpa2Personal
    ) -> WiFiNetwork {
        WiFiNetwork(
            id: NetworkObservationID(ssid: ssid, bssid: bssid),
            ssid: ssid,
            bssid: bssid,
            rssi: rssi,
            channel: ChannelInfo(primary: channel, band: band, widthMHz: widthMHz),
            security: SecurityInfo(
                kind: security,
                hasWPAInformationElement: false,
                hasRSNInformationElement: true
            ),
            isConnected: isConnected,
            observedAt: Date(timeIntervalSince1970: 0)
        )
    }
}
