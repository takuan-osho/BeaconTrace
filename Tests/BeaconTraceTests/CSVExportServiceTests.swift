@testable import BeaconTraceFeature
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

    @Test("CSV exports typed security display names unchanged")
    func csvExportsTypedSecurityDisplayNamesUnchanged() {
        for kind in typedSecurityKinds {
            let csv = CSVExportService().csv(
                for: [
                    network(
                        ssid: "CSV-SENTINEL",
                        bssid: "aa:bb:cc:dd:ee:ff",
                        security: kind,
                        isConnected: false
                    )
                ],
                redactsSensitiveIdentifiers: false
            )

            #expect(csv.localizedStandardContains(kind.displayName))
        }
    }

    @Test("CSV stays English and locale-stable under Japanese app override")
    func csvStaysEnglishAndLocaleStableUnderJapaneseAppOverride() {
        let csv = L10n.withAppLanguage(.japanese) {
            CSVExportService().csv(
                for: [
                    network(
                        ssid: "CSV-SENTINEL",
                        bssid: "aa:bb:cc:dd:ee:ff",
                        isConnected: true
                    )
                ],
                redactsSensitiveIdentifiers: false
            )
        }

        #expect(csv.split(separator: "\n").first == "SSID,BSSID,RSSI,Band,Channel,Width,Security,Connected,Observed At")
        #expect(csv.localizedStandardContains("Yes"))
        #expect(csv.localizedStandardContains("1970-01-01T00:00:00Z"))
    }

    private func network(ssid: String, bssid: String, isConnected: Bool) -> WiFiNetwork {
        network(ssid: ssid, bssid: bssid, security: .wpa2Personal, isConnected: isConnected)
    }

    private func network(ssid: String, bssid: String, security: SecurityKind, isConnected: Bool) -> WiFiNetwork {
        WiFiNetwork(
            id: NetworkObservationID(ssid: ssid, bssid: BSSID(bssid)),
            ssid: ssid,
            bssid: BSSID(bssid),
            rssi: -55,
            channel: ChannelInfo(primary: 6, band: .twoPointFourGHz, widthMHz: 20),
            security: SecurityInfo(
                kind: security,
                hasWPAInformationElement: false,
                hasRSNInformationElement: true
            ),
            isConnected: isConnected,
            observedAt: Date(timeIntervalSince1970: 0)
        )
    }

    private var typedSecurityKinds: [SecurityKind] {
        [
            .open,
            .insecureLegacySecurity,
            .owe,
            .wpaPersonal,
            .wpaEnterprise,
            .wpaWpa2Personal,
            .wpaWpa2Enterprise,
            .wpa2Personal,
            .wpa2Wpa3Personal,
            .wpa3Personal,
            .wpa2Enterprise,
            .wpa2Wpa3Enterprise,
            .wpa3Enterprise,
            .wpa3Enterprise192Bit,
            .enhancedOpenTransition,
            .unsupportedOrUnrecognizedRSN,
            .unknown
        ]
    }
}
