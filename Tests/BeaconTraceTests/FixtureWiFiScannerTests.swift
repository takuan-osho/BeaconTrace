@testable import BeaconTraceFeature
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
        #expect(snapshot.networks.contains { $0.ssid == nil && $0.bssid == nil })
        #expect(snapshot.networks.contains { $0.ssid == "DuplicateLab" })
        #expect(snapshot.networks.filter { $0.ssid == "DuplicateLab" }.count == 2)
        #expect(snapshot.networks.contains { $0.ssid == "Missing-BSSID" && $0.bssid == nil })
        #expect(snapshot.networks.contains { $0.ssid == nil && $0.bssid == nil && $0.channel.widthMHz == nil })
        #expect(snapshot.networks.contains { $0.isConnected })
        #expect(bands == [.twoPointFourGHz, .fiveGHz, .sixGHz])
    }

    @Test("Fixture privacy presentation covers all matrix rows")
    func fixturePrivacyPresentationCoversAllMatrixRows() async throws {
        let snapshot = try await FixtureWiFiScanner().scan()
        let privacyContext = PrivacyDisplayContext(
            mode: .privacy,
            networks: snapshot.networks,
            protectedBSSIDLabel: "Protected"
        )
        let model = AnalysisSurfaceModel(networks: snapshot.networks, privacyContext: privacyContext)
        let signalRows = model.signalRows
        let rawIdentifiers = snapshot.networks.flatMap { network in
            [network.ssid, network.bssid?.value].compactMap(\.self)
        }

        #expect(signalRows.count == snapshot.networks.count)
        #expect(signalRows.allSatisfy { row in
            rawIdentifiers.allSatisfy { identifier in
                !row.displayName.localizedStandardContains(identifier)
                    && !row.bssid.localizedStandardContains(identifier)
            }
        })
        #expect(signalRows.allSatisfy { $0.bssid == "Protected" })
        #expect(signalRows.allSatisfy { !$0.isConnected })
        #expect(Set(signalRows.map(\.displayName)).count == snapshot.networks.count)
        #expect(signalRows.contains { $0.widthMHz == 20 })
        #expect(model.channelOccupancy.contains { $0.widthMHz == 20 })
    }

    @Test("Privacy aliases reset for each display context")
    func privacyAliasesResetForEachDisplayContext() async throws {
        let snapshot = try await FixtureWiFiScanner().scan()
        let firstContext = PrivacyDisplayContext(mode: .privacy, networks: snapshot.networks)
        let secondContext = PrivacyDisplayContext(mode: .privacy, networks: Array(snapshot.networks.dropFirst()))
        let firstNetwork = snapshot.networks.sorted(by: NetworkOrdering.privacyAliasPrecedes)[0]
        let secondNetwork = Array(snapshot.networks.dropFirst()).sorted(by: NetworkOrdering.privacyAliasPrecedes)[0]

        #expect(firstContext.displayName(for: firstNetwork).value == "Network 01")
        #expect(secondContext.displayName(for: secondNetwork).value == "Network 01")
    }
}
