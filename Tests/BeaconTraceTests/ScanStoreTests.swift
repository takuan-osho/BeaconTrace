@testable import BeaconTrace
import BeaconTraceCore
import Foundation
import Testing

@MainActor
@Suite("Scan store")
struct ScanStoreTests {
    @Test("Starts auto scan on launch when default is enabled and location is authorized")
    func startsAutoScanOnLaunchWhenDefaultEnabledAndAuthorized() async {
        let recorder = ScanRecorder()
        let store = ScanStore(
            scanner: RecordingScanner(recorder: recorder),
            settingsStore: SettingsStore(defaults: makeDefaults(defaultAutoScanEnabled: true)),
            locationPermissionService: FakeLocationPermissionService(state: .authorized)
        )

        #expect(await waitForScan(recorder))
        store.setAutoScanEnabled(false)
    }

    @Test("Starts auto scan after location authorization changes")
    func startsAutoScanAfterLocationAuthorizationChanges() async {
        let recorder = ScanRecorder()
        let permissionService = FakeLocationPermissionService(state: .notDetermined)
        let store = ScanStore(
            scanner: RecordingScanner(recorder: recorder),
            settingsStore: SettingsStore(defaults: makeDefaults(defaultAutoScanEnabled: true)),
            locationPermissionService: permissionService
        )

        #expect(store.scanState == .permissionRequired)

        permissionService.authorize()

        #expect(await waitForScan(recorder))
        store.setAutoScanEnabled(false)
    }

    @Test("Manual scan requests permission when location is not determined")
    func manualScanRequestsPermissionWhenLocationIsNotDetermined() async {
        let permissionService = FakeLocationPermissionService(state: .notDetermined)
        let store = ScanStore(
            scanner: EmptyScanner(),
            settingsStore: SettingsStore(defaults: makeDefaults()),
            locationPermissionService: permissionService
        )

        store.scanNow()
        await Task.yield()

        #expect(store.scanState == .permissionRequired)
        #expect(permissionService.requestAuthorizationCallCount == 1)
    }

    @Test("Auto scan toggle requests location permission once when not determined")
    func autoScanToggleRequestsLocationPermissionOnceWhenNotDetermined() async {
        let permissionService = FakeLocationPermissionService(state: .notDetermined)
        let store = ScanStore(
            scanner: EmptyScanner(),
            settingsStore: SettingsStore(defaults: makeDefaults()),
            locationPermissionService: permissionService
        )

        store.setAutoScanEnabled(true)
        await Task.yield()

        #expect(store.scanState == .permissionRequired)
        #expect(permissionService.requestAuthorizationCallCount == 1)

        store.setAutoScanEnabled(false)
    }

    @Test("Authorization denial stops active auto scan")
    func authorizationDenialStopsActiveAutoScan() async {
        let recorder = ScanRecorder()
        let permissionService = FakeLocationPermissionService(state: .authorized)
        let store = ScanStore(
            scanner: RecordingScanner(recorder: recorder),
            settingsStore: SettingsStore(defaults: makeDefaults(defaultAutoScanEnabled: true)),
            locationPermissionService: permissionService
        )

        #expect(await waitForScan(recorder))

        permissionService.deny()
        await Task.yield()

        #expect(store.scanState == .permissionRequired)
        #expect(store.isAutoScanEnabled)
    }

    @Test("Authorization denial prevents active scan from publishing")
    func authorizationDenialPreventsActiveScanFromPublishing() async {
        let gate = ScanGate()
        let permissionService = FakeLocationPermissionService(state: .authorized)
        let store = ScanStore(
            scanner: SuspendedScanner(gate: gate),
            settingsStore: SettingsStore(defaults: makeDefaults(defaultAutoScanEnabled: true)),
            locationPermissionService: permissionService
        )

        #expect(await gate.waitForScanStart())

        permissionService.deny()
        await gate.release()
        try? await Task.sleep(for: .milliseconds(50))

        #expect(store.scanState == .permissionRequired)
        #expect(store.latestSnapshot.networks.isEmpty)
        #expect(store.isAutoScanEnabled)
    }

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
            selectedSecurity: .wpa2Personal
        )

        #expect(store.filteredNetworks.compactMap(\.ssid) == ["Studio-5G"])
        #expect(store.channelOccupancyNetworks.compactMap(\.ssid) == ["Studio-2G", "Studio-5G"])
    }

    @Test("Clears identifier search for privacy mode")
    func clearsIdentifierSearchForPrivacyMode() {
        let settingsStore = SettingsStore(defaults: makeDefaults())
        let store = ScanStore(
            scanner: EmptyScanner(),
            settingsStore: settingsStore,
            locationPermissionService: LocationPermissionService(),
            startsAuthorized: true
        )
        store.filterState.query = "Studio"

        store.setPrivacyModeEnabled(true)

        #expect(store.filterState.query.isEmpty)
        #expect(settingsStore.privacyModeEnabled)
    }

    @Test("Privacy mode display networks ignore identifier query")
    func privacyModeDisplayNetworksIgnoreIdentifierQuery() {
        let settingsStore = SettingsStore(defaults: makeDefaults())
        let store = ScanStore(
            scanner: EmptyScanner(),
            settingsStore: settingsStore,
            locationPermissionService: LocationPermissionService(),
            startsAuthorized: true
        )
        store.latestSnapshot = ScanSnapshot(
            networks: [
                network(ssid: "Studio-2G", band: .twoPointFourGHz, security: "WPA2-Personal"),
                network(ssid: "Kitchen-5G", band: .fiveGHz, security: "WPA2-Personal"),
                network(ssid: "Studio-Open", band: .twoPointFourGHz, security: "Open")
            ],
            scannedAt: Date(),
            duration: .milliseconds(10)
        )
        store.filterState = FilterState(
            query: "Studio",
            selectedBand: .twoPointFourGHz,
            selectedSecurity: .wpa2Personal
        )

        #expect(store.filteredNetworks.compactMap(\.ssid) == ["Studio-2G"])

        store.setPrivacyModeEnabled(true)
        store.filterState.query = "Studio"

        #expect(store.filteredNetworks.compactMap(\.ssid) == ["Studio-2G"])
        #expect(store.channelOccupancyNetworks.compactMap(\.ssid) == ["Studio-2G", "Kitchen-5G"])
    }

    @Test("Security options use stable SecurityKind ordering")
    func securityOptionsUseStableSecurityKindOrdering() {
        let store = ScanStore(
            scanner: EmptyScanner(),
            settingsStore: SettingsStore(defaults: makeDefaults()),
            locationPermissionService: LocationPermissionService(),
            startsAuthorized: true
        )
        store.latestSnapshot = ScanSnapshot(
            networks: [
                network(ssid: "Legacy-B", band: .fiveGHz, security: "Legacy 2"),
                network(ssid: "Legacy-C", band: .fiveGHz, security: "Legacy 10"),
                network(ssid: "WPA3", band: .fiveGHz, security: "WPA3-Personal"),
                network(ssid: "Open", band: .twoPointFourGHz, security: "Open"),
                network(ssid: "WPA2", band: .fiveGHz, security: "WPA2-Personal"),
                network(ssid: "Legacy-A", band: .fiveGHz, security: "Legacy 1")
            ],
            scannedAt: Date(),
            duration: .milliseconds(10)
        )

        #expect(store.securityOptions == [
            .open,
            .wpa2Personal,
            .wpa3Personal,
            .legacy("Legacy 1"),
            .legacy("Legacy 2"),
            .legacy("Legacy 10")
        ])
    }

    private func makeDefaults(defaultAutoScanEnabled: Bool = false) -> UserDefaults {
        let suiteName = "BeaconTraceScanStoreTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        defaults.set(defaultAutoScanEnabled, forKey: "defaultAutoScanEnabled")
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

private struct RecordingScanner: WiFiScanning {
    let recorder: ScanRecorder

    func scan() async throws -> ScanSnapshot {
        await recorder.recordScan()
        return .empty
    }
}

private struct SuspendedScanner: WiFiScanning {
    let gate: ScanGate

    func scan() async throws -> ScanSnapshot {
        await gate.markStarted()
        await gate.waitUntilReleased()
        return ScanSnapshot(
            networks: [
                WiFiNetwork(
                    id: NetworkObservationID(ssid: "Stale", bssid: nil),
                    ssid: "Stale",
                    bssid: nil,
                    rssi: -50,
                    channel: ChannelInfo(primary: 6, band: .twoPointFourGHz, widthMHz: 20),
                    security: SecurityInfo(
                        displayName: "WPA2-Personal",
                        hasWPAInformationElement: false,
                        hasRSNInformationElement: true
                    ),
                    isConnected: false,
                    observedAt: Date()
                )
            ],
            scannedAt: Date(),
            duration: .milliseconds(10)
        )
    }
}

private actor ScanRecorder {
    private var scanCount = 0
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func recordScan() {
        scanCount += 1
        waiters.forEach { $0.resume() }
        waiters.removeAll()
    }

    func waitForScan() async {
        if scanCount > 0 {
            return
        }

        await withCheckedContinuation { continuation in
            waiters.append(continuation)
        }
    }
}

private actor ScanGate {
    private var didStart = false
    private var isReleased = false
    private var startWaiters: [CheckedContinuation<Void, Never>] = []
    private var releaseWaiters: [CheckedContinuation<Void, Never>] = []

    func markStarted() {
        didStart = true
        startWaiters.forEach { $0.resume() }
        startWaiters.removeAll()
    }

    func waitForScanStart() async -> Bool {
        await withTaskGroup(of: Bool.self) { group in
            group.addTask {
                await self.waitForStart()
                return true
            }
            group.addTask {
                try? await Task.sleep(for: .seconds(1))
                return false
            }

            let result = await group.next() ?? false
            group.cancelAll()
            return result
        }
    }

    func waitForStart() async {
        if didStart {
            return
        }

        await withCheckedContinuation { continuation in
            startWaiters.append(continuation)
        }
    }

    func release() {
        isReleased = true
        releaseWaiters.forEach { $0.resume() }
        releaseWaiters.removeAll()
    }

    func waitUntilReleased() async {
        if isReleased {
            return
        }

        await withCheckedContinuation { continuation in
            releaseWaiters.append(continuation)
        }
    }
}

@MainActor
private final class FakeLocationPermissionService: LocationPermissionProviding {
    var authorizationState: LocationAuthorizationState
    var onAuthorizationChange: (@MainActor (LocationAuthorizationState) -> Void)?
    private(set) var requestAuthorizationCallCount = 0

    init(state: LocationAuthorizationState) {
        authorizationState = state
    }

    func requestAuthorization() {
        requestAuthorizationCallCount += 1
    }

    func authorize() {
        authorizationState = .authorized
        onAuthorizationChange?(.authorized)
    }

    func deny() {
        authorizationState = .denied
        onAuthorizationChange?(.denied)
    }
}

private func waitForScan(_ recorder: ScanRecorder) async -> Bool {
    await withTaskGroup(of: Bool.self) { group in
        group.addTask {
            await recorder.waitForScan()
            return true
        }
        group.addTask {
            try? await Task.sleep(for: .seconds(1))
            return false
        }

        let result = await group.next() ?? false
        group.cancelAll()
        return result
    }
}
