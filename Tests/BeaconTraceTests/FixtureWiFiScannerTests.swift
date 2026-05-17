@testable import BeaconTrace
import BeaconTraceCore
import Testing

@Suite("Fixture Wi-Fi scanner")
struct FixtureWiFiScannerTests {
    @Test("Provides representative fixture networks")
    func providesRepresentativeFixtureNetworks() async throws {
        let snapshot = try await FixtureWiFiScanner().scan()
        let bands = Set(snapshot.networks.map(\.channel.band))

        #expect(snapshot.networks.count == 12)
        #expect(snapshot.networks.contains { $0.ssid == nil })
        #expect(snapshot.networks.contains { $0.isConnected })
        #expect(bands == [.twoPointFourGHz, .fiveGHz, .sixGHz])
    }
}
