import BeaconTraceCore
import Foundation

struct FixtureWiFiScanner: WiFiScanning {
    func scan() async throws -> ScanSnapshot {
        let calculator = ChannelBlockCalculator()
        let observedAt = Date()
        let networks = [
            network("Short-Sentinel", "00:11:22:33:44:01", -43, 1, .twoPointFourGHz, 20, false, calculator, observedAt),
            network(
                "Very-Long-Sentinel-Network-Name",
                "00:11:22:33:44:02",
                -58,
                3,
                .twoPointFourGHz,
                20,
                false,
                calculator,
                observedAt
            ),
            network("BeaconTrace-Lab", "00:11:22:33:44:03", -61, 6, .twoPointFourGHz, 40, true, calculator, observedAt),
            network(nil, "00:11:22:33:44:04", -72, 6, .twoPointFourGHz, 20, false, calculator, observedAt),
            network("DuplicateLab", "00:11:22:33:44:05", -78, 10, .twoPointFourGHz, 20, false, calculator, observedAt),
            network("DuplicateLab", "00:11:22:33:44:06", -78, 11, .twoPointFourGHz, 20, false, calculator, observedAt),
            network("Missing-BSSID", nil, -55, 36, .fiveGHz, 80, false, calculator, observedAt),
            network(nil, nil, -67, 56, .fiveGHz, nil, false, calculator, observedAt),
            network("Media", "00:11:22:33:44:09", -74, 100, .fiveGHz, 160, false, calculator, observedAt),
            network("Workshop", "00:11:22:33:44:0a", -82, 149, .fiveGHz, 80, false, calculator, observedAt),
            network("Lab-6G", "00:11:22:33:44:0b", -69, 37, .sixGHz, 160, false, calculator, observedAt),
            network(nil, "00:11:22:33:44:0c", -88, 101, .sixGHz, 80, false, calculator, observedAt)
        ]

        return ScanSnapshot(networks: networks, scannedAt: observedAt, duration: .milliseconds(80))
    }

    private func network(
        _ ssid: String?,
        _ bssidValue: String?,
        _ rssi: Int,
        _ primary: Int,
        _ band: WiFiBand,
        _ widthMHz: Int?,
        _ isConnected: Bool,
        _ calculator: ChannelBlockCalculator,
        _ observedAt: Date
    ) -> WiFiNetwork {
        let bssid = BSSID(bssidValue)
        return WiFiNetwork(
            id: NetworkObservationID(ssid: ssid, bssid: bssid),
            ssid: ssid,
            bssid: bssid,
            rssi: rssi,
            channel: calculator.channelInfo(primary: primary, band: band, widthMHz: widthMHz),
            security: SecurityInfo(
                displayName: "WPA2-Personal",
                hasWPAInformationElement: false,
                hasRSNInformationElement: true
            ),
            isConnected: isConnected,
            observedAt: observedAt
        )
    }
}
