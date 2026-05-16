import Foundation

public actor ScanScheduler {
    private var activeScan: Task<ScanSnapshot, any Error>?

    public init() {}

    public func scan(using scanner: any WiFiScanning) async throws -> ScanSnapshot {
        if let activeScan {
            return try await activeScan.value
        }

        let task = Task {
            try await scanner.scan()
        }

        activeScan = task
        defer {
            activeScan = nil
        }

        return try await task.value
    }
}
