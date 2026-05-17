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

    @Test("Builds raised cosine channel occupancy curves")
    func buildsRaisedCosineChannelOccupancyCurves() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Connected", rssi: -57, channel: 6, widthMHz: 40, isConnected: true)
        ])

        let row = model.channelOccupancy(for: .twoPointFourGHz)[0]

        #expect(row.channelDomain == 2.0...10.0)
        #expect(row.estimatedSignal(at: 6.0) == -57.0)
        #expect(row.estimatedSignal(at: 2.0) == ChannelOccupancyModel.noiseFloorRSSI)
        #expect(row.estimatedSignal(at: 10.0) == ChannelOccupancyModel.noiseFloorRSSI)
        #expect(row.estimatedSignal(at: 5.0) > row.estimatedSignal(at: 3.0))
        #expect(row.estimatedSignal(at: 7.0) > row.estimatedSignal(at: 9.0))
    }

    @Test("Clamps channel occupancy curve peaks to chart ceiling")
    func clampsChannelOccupancyCurvePeaks() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Very Strong", rssi: -20, channel: 6, widthMHz: 20)
        ])

        let row = model.channelOccupancy(for: .twoPointFourGHz)[0]

        #expect(row.visiblePeakRSSI == ChannelOccupancyModel.chartCeilingRSSI)
        #expect(row.estimatedSignal(at: 6.0) == ChannelOccupancyModel.chartCeilingRSSI)
    }

    @Test("Clamps weak channel occupancy peaks to the noise floor")
    func clampsWeakChannelOccupancyPeaksToNoiseFloor() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Too Weak", rssi: -100, channel: 6, widthMHz: 20)
        ])

        let row = model.channelOccupancy(for: .twoPointFourGHz)[0]

        #expect(row.visiblePeakRSSI == ChannelOccupancyModel.noiseFloorRSSI)
        #expect(row.estimatedSignal(at: 6.0) == ChannelOccupancyModel.noiseFloorRSSI)
        #expect(row.estimatedSignal(at: 5.0) == ChannelOccupancyModel.noiseFloorRSSI)
    }

    @Test("Supports empty network lists")
    func supportsEmptyNetworkLists() {
        let model = AnalysisSurfaceModel(networks: [])

        #expect(model.signalRows.isEmpty)
        #expect(model.channelOccupancy.isEmpty)
    }

    @Test("Distinguishes literal hidden SSIDs from placeholders")
    func distinguishesLiteralHiddenSSIDFromPlaceholders() {
        let literalHiddenSSID = network(ssid: "(hidden)", rssi: -60, channel: 1)
        let placeholderNetwork = network(ssid: nil, rssi: -70, channel: 6, includesBSSID: false)
        let model = AnalysisSurfaceModel(networks: [literalHiddenSSID, placeholderNetwork])

        let literalRow = model.signalRows.first { $0.id == literalHiddenSSID.id }
        let placeholderRow = model.signalRows.first { $0.id == placeholderNetwork.id }

        #expect(literalRow?.displayName == "(hidden)")
        #expect(literalRow?.displayNameIsPlaceholder == false)
        #expect(placeholderRow?.displayName == "(hidden)")
        #expect(placeholderRow?.displayNameIsPlaceholder == true)
    }

    private func network(
        ssid: String?,
        rssi: Int,
        channel: Int,
        band: WiFiBand = .twoPointFourGHz,
        widthMHz: Int? = 20,
        isConnected: Bool = false,
        includesBSSID: Bool = true
    ) -> WiFiNetwork {
        let calculator = ChannelBlockCalculator()
        let suffixes = [
            1: "01",
            6: "06",
            11: "0b",
            36: "24"
        ]
        let resolvedBSSID = includesBSSID ? BSSID("00:11:22:33:44:\(suffixes[channel] ?? "ff")") : nil
        return WiFiNetwork(
            id: NetworkObservationID(ssid: ssid, bssid: resolvedBSSID),
            ssid: ssid,
            bssid: resolvedBSSID,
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
