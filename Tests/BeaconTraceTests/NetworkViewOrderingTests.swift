@testable import BeaconTraceFeature
import BeaconTraceCore
import Foundation
import Testing

@Suite("Network view ordering")
struct NetworkViewOrderingTests {
    @MainActor
    @Test("Default table ordering applies deterministic RSSI fallback")
    func defaultTableOrderingAppliesDeterministicRSSIFallback() {
        let rows = AnalysisSurfaceModel(networks: [
            network(ssid: "Alpha", rssi: -50, channel: 6, bssidValue: "aa:bb:cc:dd:ee:01"),
            network(ssid: "Zebra", rssi: -50, channel: 1, bssidValue: "aa:bb:cc:dd:ee:02")
        ]).signalRows

        let sortedRows = NetworkTableView.sortedRows(
            Array(rows.reversed()),
            using: NetworkTableView.defaultSortOrder
        )

        #expect(sortedRows.map(\.displayName) == ["Alpha", "Zebra"])
    }

    @Test("Chart legend ordering uses deterministic fallback")
    func chartLegendOrderingUsesDeterministicFallback() {
        let rows = AnalysisSurfaceModel(networks: [
            network(ssid: "Connected-Weaker", rssi: -70, channel: 11, bssidValue: "aa:bb:cc:dd:ee:03", isConnected: true),
            network(ssid: "Alpha", rssi: -50, channel: 6, bssidValue: "aa:bb:cc:dd:ee:01"),
            network(ssid: "Zebra", rssi: -50, channel: 1, bssidValue: "aa:bb:cc:dd:ee:02")
        ]).channelOccupancy(for: .twoPointFourGHz)

        let legendRows = AnalyzerChartOrdering.legendRows(from: Array(rows.reversed()))

        #expect(legendRows.map(\.displayName) == ["Connected-Weaker", "Zebra", "Alpha"])
    }

    private func network(
        ssid: String,
        rssi: Int,
        channel: Int,
        bssidValue: String,
        isConnected: Bool = false
    ) -> WiFiNetwork {
        let calculator = ChannelBlockCalculator()
        let bssid = BSSID(bssidValue)
        return WiFiNetwork(
            id: NetworkObservationID(ssid: ssid, bssid: bssid),
            ssid: ssid,
            bssid: bssid,
            rssi: rssi,
            channel: calculator.channelInfo(primary: channel, band: .twoPointFourGHz, widthMHz: 20),
            security: SecurityInfo(
                kind: .wpa2Personal,
                hasWPAInformationElement: false,
                hasRSNInformationElement: true
            ),
            isConnected: isConnected,
            observedAt: Date(timeIntervalSince1970: 0)
        )
    }
}
