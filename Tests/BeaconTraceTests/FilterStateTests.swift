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
            security: .wpa2Personal
        )
        let differentSecurityNetwork = network(
            ssid: "Studio",
            band: .twoPointFourGHz,
            security: .open
        )
        let differentQueryNetwork = network(
            ssid: "Kitchen",
            band: .twoPointFourGHz,
            security: .wpa2Personal
        )
        let filter = FilterState(
            query: "studio",
            selectedBand: .fiveGHz,
            selectedSecurity: .wpa2Personal
        )

        #expect(!filter.matches(matchingSecurityNetwork))
        #expect(filter.matchesIgnoringBand(matchingSecurityNetwork))
        #expect(!filter.matchesIgnoringBand(differentSecurityNetwork))
        #expect(!filter.matchesIgnoringBand(differentQueryNetwork))
    }

    private func network(
        ssid: String,
        band: WiFiBand,
        security: SecurityKind
    ) -> WiFiNetwork {
        WiFiNetwork(
            id: NetworkObservationID(ssid: ssid, bssid: nil),
            ssid: ssid,
            bssid: nil,
            rssi: -60,
            channel: ChannelInfo(primary: 1, band: band),
            security: SecurityInfo(
                kind: security,
                hasWPAInformationElement: false,
                hasRSNInformationElement: security != .open
            ),
            isConnected: false,
            observedAt: Date()
        )
    }
}
