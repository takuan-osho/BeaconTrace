import BeaconTraceCore
import Foundation
import Testing

@Suite("Filter state")
struct FilterStateTests {
    @Test("Can ignore only band filtering for channel occupancy")
    func ignoresOnlyBandFilteringForChannelOccupancy() {
        let matchingSecurityNetwork = network(
            ssid: "Studio",
            band: .twoPointFourGHz,
            security: "WPA2-Personal"
        )
        let differentSecurityNetwork = network(
            ssid: "Studio",
            band: .twoPointFourGHz,
            security: "Open"
        )
        let differentQueryNetwork = network(
            ssid: "Kitchen",
            band: .twoPointFourGHz,
            security: "WPA2-Personal"
        )
        let filter = FilterState(
            query: "studio",
            selectedBand: .fiveGHz,
            selectedSecurity: "WPA2-Personal"
        )

        #expect(!filter.matches(matchingSecurityNetwork))
        #expect(filter.matches(matchingSecurityNetwork, ignoresBand: true))
        #expect(!filter.matches(differentSecurityNetwork, ignoresBand: true))
        #expect(!filter.matches(differentQueryNetwork, ignoresBand: true))
    }

    private func network(
        ssid: String,
        band: WiFiBand,
        security: String
    ) -> WiFiNetwork {
        WiFiNetwork(
            id: NetworkObservationID(ssid: ssid, bssid: nil),
            ssid: ssid,
            bssid: nil,
            rssi: -60,
            channel: ChannelInfo(primary: 1, band: band),
            security: SecurityInfo(
                displayName: security,
                hasWPAInformationElement: false,
                hasRSNInformationElement: security != "Open"
            ),
            isConnected: false,
            observedAt: Date()
        )
    }
}
