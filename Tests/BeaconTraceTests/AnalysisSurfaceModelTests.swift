import BeaconTraceCore
import Foundation
import Testing

@Suite("Analysis surface models")
struct AnalysisSurfaceModelTests {
    @Test("Maps RSSI to clamped signal quality")
    func mapsSignalQuality() {
        #expect(SignalQuality(rssi: -95).percentage == 0)
        #expect(SignalQuality(rssi: -65).percentage == 50)
        #expect(SignalQuality(rssi: -35).percentage == 100)
        #expect(SignalQuality(rssi: -48).category == .excellent)
        #expect(SignalQuality(rssi: -68).category == .fair)
    }

    @Test("Orders strongest signals by RSSI")
    func ordersStrongestSignals() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Weak", rssi: -82, channel: 1),
            network(ssid: "Strong", rssi: -48, channel: 6),
            network(ssid: "Middle", rssi: -65, channel: 11)
        ])

        #expect(model.strongestSignals().map(\.displayName) == ["Strong", "Middle", "Weak"])
    }

    @Test("Builds channel occupancy from channel blocks")
    func buildsChannelOccupancy() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Connected", rssi: -57, channel: 6, widthMHz: 40, isConnected: true),
            network(ssid: "Hidden", rssi: -76, channel: 36, band: .fiveGHz, widthMHz: 80)
        ])

        let twoPointFour = model.channelOccupancy(for: .twoPointFourGHz)

        #expect(twoPointFour.count == 1)
        #expect(twoPointFour[0].displayName == "Connected")
        #expect(twoPointFour[0].widthMHz == 40)
        #expect(twoPointFour[0].lowerChannel == 2.0)
        #expect(twoPointFour[0].upperChannel == 10.0)
        #expect(twoPointFour[0].isConnected)
    }

    @Test("Supports empty network lists")
    func supportsEmptyNetworkLists() {
        let model = AnalysisSurfaceModel(networks: [])

        #expect(model.signalRows.isEmpty)
        #expect(model.channelOccupancy.isEmpty)
    }

    private func network(
        ssid: String?,
        rssi: Int,
        channel: Int,
        band: WiFiBand = .twoPointFourGHz,
        widthMHz: Int? = 20,
        isConnected: Bool = false
    ) -> WiFiNetwork {
        let calculator = ChannelBlockCalculator()
        let suffixes = [
            1: "01",
            6: "06",
            11: "0b",
            36: "24"
        ]
        let bssid = BSSID("00:11:22:33:44:\(suffixes[channel] ?? "ff")")
        return WiFiNetwork(
            id: NetworkObservationID(ssid: ssid, bssid: bssid),
            ssid: ssid,
            bssid: bssid,
            rssi: rssi,
            channel: calculator.channelInfo(primary: channel, band: band, widthMHz: widthMHz),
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
