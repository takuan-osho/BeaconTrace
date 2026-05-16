import BeaconTraceCore
import Foundation
import Testing

@Suite("Scan scheduler")
struct ScanSchedulerTests {
    @Test("Coalesces concurrent scans into one scanner call")
    func coalescesConcurrentScans() async throws {
        let scheduler = ScanScheduler()
        let scanner = DelayedScanner()

        async let first = scheduler.scan(using: scanner)
        async let second = scheduler.scan(using: scanner)

        let snapshots = try await [first, second]

        #expect(snapshots.count == 2)
        #expect(await scanner.callCount == 1)
    }
}

private actor DelayedScanner: WiFiScanning {
    private(set) var callCount = 0

    func scan() async throws -> ScanSnapshot {
        callCount += 1
        try await Task.sleep(for: .milliseconds(50))
        return ScanSnapshot(networks: [], scannedAt: Date())
    }
}
