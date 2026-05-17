@testable import BeaconTrace
import BeaconTraceCore
import Foundation
import Testing

@MainActor
@Suite("Scan store")
struct ScanStoreTests {
    @Test("Channel occupancy networks ignore only the sidebar band filter")
    func channelOccupancyNetworksIgnoreOnlySidebarBandFilter() {
        let store = ScanStore(
            scanner: EmptyScanner(),
            settingsStore: SettingsStore(defaults: makeDefaults()),
            locationPermissionService: LocationPermissionService(),
            startsAuthorized: true
        )
        store.latestSnapshot = ScanSnapshot(
            networks: [
                network(ssid: "Studio-2G", band: .twoPointFourGHz, security: "WPA2-Personal"),
                network(ssid: "Studio-5G", band: .fiveGHz, security: "WPA2-Personal"),
                network(ssid: "Studio-Open", band: .twoPointFourGHz, security: "Open"),
                network(ssid: "Kitchen-5G", band: .fiveGHz, security: "WPA2-Personal")
            ],
            scannedAt: Date(),
            duration: .milliseconds(10)
        )
        store.filterState = FilterState(
            query: "Studio",
            selectedBand: .fiveGHz,
            selectedSecurity: "WPA2-Personal"
        )

        #expect(store.filteredNetworks.compactMap(\.ssid) == ["Studio-5G"])
        #expect(store.channelOccupancyNetworks.compactMap(\.ssid) == ["Studio-2G", "Studio-5G"])
    }

    private func makeDefaults() -> UserDefaults {
        let suiteName = "BeaconTraceScanStoreTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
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
            channel: ChannelInfo(primary: band == .fiveGHz ? 36 : 6, band: band, widthMHz: 20),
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

private struct EmptyScanner: WiFiScanning {
    func scan() async throws -> ScanSnapshot {
        .empty
    }
}
