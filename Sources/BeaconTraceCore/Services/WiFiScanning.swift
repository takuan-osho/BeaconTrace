import Foundation

public protocol WiFiScanning: Sendable {
    func scan() async throws -> ScanSnapshot
}
