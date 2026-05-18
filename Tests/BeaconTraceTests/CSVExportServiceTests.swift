@testable import BeaconTrace
import BeaconTraceCore
import Foundation
import Testing

@MainActor
@Suite("CSV export service")
struct CSVExportServiceTests {
    @Test("Redacted CSV omits sensitive identifiers and connected AP identity")
    func redactedCSVOmitsSensitiveIdentifiersAndConnectedAPIdentity() {
        let csv = CSVExportService().csv(
            for: [
                network(
                    ssid: "CSV-SENTINEL",
                    bssid: "aa:bb:cc:dd:ee:ff",
                    isConnected: true
                )
            ],
            redactsSensitiveIdentifiers: true
        )

        #expect(!csv.localizedStandardContains("CSV-SENTINEL"))
        #expect(!csv.localizedStandardContains("aa:bb:cc"))
        #expect(!csv.localizedStandardContains("Yes"))
        #expect(csv.localizedStandardContains("[redacted]"))
    }

    @Test("Raw CSV remains available only when explicitly requested")
    func rawCSVRemainsAvailableOnlyWhenExplicitlyRequested() {
        let csv = CSVExportService().csv(
            for: [
                network(
                    ssid: "CSV-SENTINEL",
                    bssid: "aa:bb:cc:dd:ee:ff",
                    isConnected: true
                )
            ],
            redactsSensitiveIdentifiers: false
        )

        #expect(csv.localizedStandardContains("CSV-SENTINEL"))
        #expect(csv.localizedStandardContains("aa:bb:cc:dd:ee:ff"))
        #expect(csv.localizedStandardContains("Yes"))
    }

    private func network(ssid: String, bssid: String, isConnected: Bool) -> WiFiNetwork {
        WiFiNetwork(
            id: NetworkObservationID(ssid: ssid, bssid: BSSID(bssid)),
            ssid: ssid,
            bssid: BSSID(bssid),
            rssi: -55,
            channel: ChannelInfo(primary: 6, band: .twoPointFourGHz, widthMHz: 20),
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
