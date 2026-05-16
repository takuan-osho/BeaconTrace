import Foundation

public struct ScanSnapshot: Equatable, Sendable {
    public var networks: [WiFiNetwork]
    public var scannedAt: Date
    public var duration: Duration?

    public init(networks: [WiFiNetwork], scannedAt: Date, duration: Duration? = nil) {
        self.networks = networks
        self.scannedAt = scannedAt
        self.duration = duration
    }

    public static let empty = ScanSnapshot(networks: [], scannedAt: Date(timeIntervalSince1970: 0))
}
