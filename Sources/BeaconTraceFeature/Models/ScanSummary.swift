import BeaconTraceCore
import Foundation

struct ScanSummary: Equatable {
    var totalNetworks: Int
    var connectedNetworks: Int
    var strongestRSSI: Int?
    var scannedAt: Date

    init(networks: [WiFiNetwork], scannedAt: Date) {
        self.totalNetworks = networks.count
        self.connectedNetworks = networks.filter(\.isConnected).count
        self.strongestRSSI = networks.map(\.rssi).max()
        self.scannedAt = scannedAt
    }
}
