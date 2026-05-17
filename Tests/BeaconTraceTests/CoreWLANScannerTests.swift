@testable import BeaconTrace
import BeaconTraceCore
import Foundation
import Testing

@Suite("CoreWLAN scanner")
struct CoreWLANScannerTests {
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

    private func network(
        ssid: String?,
        bssid: BSSID?,
        rssi: Int,
        isConnected: Bool = false
    ) -> WiFiNetwork {
        WiFiNetwork(
            id: NetworkObservationID(ssid: ssid, bssid: bssid),
            ssid: ssid,
            bssid: bssid,
            rssi: rssi,
            channel: ChannelInfo(primary: 1, band: .twoPointFourGHz, widthMHz: 20),
            security: SecurityInfo(
                displayName: "WPA2-Personal",
                hasWPAInformationElement: false,
                hasRSNInformationElement: true
            ),
            isConnected: isConnected,
            observedAt: Date(timeIntervalSince1970: 0)
        )
    }
}
