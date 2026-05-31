@testable import BeaconTraceFeature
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

    @Test("Failed scan state re-localizes without another scan")
    func failedScanStateRelocalizesWithoutAnotherScan() async {
        let recorder = ScanRecorder()
        let settingsStore = SettingsStore(defaults: makeDefaults())
        let store = ScanStore(
            scanner: FailingScanner(error: .interfaceUnavailable, recorder: recorder),
            settingsStore: settingsStore,
            locationPermissionService: FakeLocationPermissionService(state: .authorized)
        )

        settingsStore.appLanguage = .english
        store.scanNow()
        #expect(await waitForScanFailure(store))

        guard case let .failed(failure) = store.scanState else {
            Issue.record("Expected failed scan state.")
            return
        }

        #expect(await recorder.scanCountValue() == 1)
        #expect(failure.localizedDescription(language: settingsStore.appLanguage) == "Wi-Fi interface is unavailable.")

        settingsStore.appLanguage = .japanese
        #expect(store.scanState == .failed(failure))
        #expect(await recorder.scanCountValue() == 1)
        #expect(failure.localizedDescription(language: settingsStore.appLanguage) == "Wi-Fi インターフェイスを利用できません。")
    }

    @Test("Auto scan interval updates persist without starting disabled auto scan")
    func autoScanIntervalUpdatesPersistWithoutStartingDisabledAutoScan() async {
        let recorder = ScanRecorder()
        let settingsStore = SettingsStore(defaults: makeDefaults())
        let store = ScanStore(
            scanner: RecordingScanner(recorder: recorder),
            settingsStore: settingsStore,
            locationPermissionService: FakeLocationPermissionService(state: .authorized)
        )

        store.setAutoScanIntervalSeconds(8.0)
        await Task.yield()

        #expect(settingsStore.autoScanIntervalSeconds == 8.0)
        #expect(store.autoScanLoopPhase == .idle)
        #expect(await recorder.scanCountValue() == 0)
    }

    @Test("Auto scan interval updates reschedule only sleeping loop")
    func autoScanIntervalUpdatesRescheduleOnlySleepingLoop() async {
        let recorder = ScanRecorder()
        let sleeper = ManualAutoScanSleeper()
        let settingsStore = SettingsStore(defaults: makeDefaults(defaultAutoScanEnabled: true, autoScanInterval: 10.0))
        let store = ScanStore(
            scanner: RecordingScanner(recorder: recorder),
            settingsStore: settingsStore,
            locationPermissionService: FakeLocationPermissionService(state: .authorized),
            autoScanSleeper: sleeper
        )

        #expect(await waitForScan(recorder, count: 1))
        #expect(await waitForAutoScanPhase(store, .sleeping))
        #expect(await sleeper.waitForSleepRequestCount(1) == [10.0])

        let generation = store.autoScanLoopGeneration
        store.setAutoScanIntervalSeconds(3.0)
        #expect(await sleeper.waitForSleepRequestCount(2) == [10.0, 3.0])

        #expect(settingsStore.autoScanIntervalSeconds == 3.0)
        #expect(store.autoScanLoopGeneration > generation)
        #expect(store.autoScanLoopPhase == .sleeping)
        #expect(await recorder.scanCountValue() == 1)

        sleeper.resumeSleepRequest(at: 1)
        #expect(await waitForScan(recorder, count: 2))

        store.setAutoScanEnabled(false)
        sleeper.resumeAll()
    }

    @Test("Auto scan interval updates during scans do not cancel the active scan")
    func autoScanIntervalUpdatesDuringScansDoNotCancelActiveScan() async {
        let gate = ScanGate()
        let settingsStore = SettingsStore(defaults: makeDefaults(defaultAutoScanEnabled: true, autoScanInterval: 10.0))
        let store = ScanStore(
            scanner: SuspendedScanner(gate: gate),
            settingsStore: settingsStore,
            locationPermissionService: FakeLocationPermissionService(state: .authorized)
        )

        #expect(await gate.waitForScanStart())
        #expect(store.autoScanLoopPhase == .scanning)

        let generation = store.autoScanLoopGeneration
        store.setAutoScanIntervalSeconds(3.0)
        await gate.release()
        #expect(await waitForAutoScanPhase(store, .sleeping))

        #expect(settingsStore.autoScanIntervalSeconds == 3.0)
        #expect(store.autoScanLoopGeneration == generation)
        #expect(store.latestSnapshot.networks.map(\.id) == [NetworkObservationID(ssid: "Stale", bssid: nil)])

        store.setAutoScanEnabled(false)
    }

    @Test(
        "Auto scan interval updates do not start permission required auto scan",
        arguments: [
            LocationAuthorizationState.notDetermined,
            .denied,
            .restricted,
            .unknown
        ]
    )
    func autoScanIntervalUpdatesDoNotStartPermissionRequiredAutoScan(
        locationState: LocationAuthorizationState
    ) async {
        let recorder = ScanRecorder()
        let permissionService = FakeLocationPermissionService(state: locationState)
        let settingsStore = SettingsStore(defaults: makeDefaults(defaultAutoScanEnabled: true, autoScanInterval: 10.0))
        let store = ScanStore(
            scanner: RecordingScanner(recorder: recorder),
            settingsStore: settingsStore,
            locationPermissionService: permissionService
        )

        #expect(store.scanState == .permissionRequired)
        let generation = store.autoScanLoopGeneration

        store.setAutoScanIntervalSeconds(3.0)
        await Task.yield()

        #expect(settingsStore.autoScanIntervalSeconds == 3.0)
        #expect(permissionService.requestAuthorizationCallCount == 0)
        #expect(store.autoScanLoopGeneration == generation)
        #expect(await recorder.scanCountValue() == 0)
    }

    @Test("Auto scan interval updates ignore same effective clamped value")
    func autoScanIntervalUpdatesIgnoreSameEffectiveClampedValue() async {
        let recorder = ScanRecorder()
        let sleeper = ManualAutoScanSleeper()
        let settingsStore = SettingsStore(defaults: makeDefaults(defaultAutoScanEnabled: true, autoScanInterval: 3.0))
        let store = ScanStore(
            scanner: RecordingScanner(recorder: recorder),
            settingsStore: settingsStore,
            locationPermissionService: FakeLocationPermissionService(state: .authorized),
            autoScanSleeper: sleeper
        )

        #expect(await waitForScan(recorder, count: 1))
        #expect(await waitForAutoScanPhase(store, .sleeping))
        #expect(await sleeper.waitForSleepRequestCount(1) == [3.0])

        let generation = store.autoScanLoopGeneration
        store.setAutoScanIntervalSeconds(1.0)
        await Task.yield()

        #expect(settingsStore.autoScanIntervalSeconds == 3.0)
        #expect(store.autoScanLoopGeneration == generation)
        #expect(await recorder.scanCountValue() == 1)
        #expect(sleeper.sleepRequestCount == 1)

        store.setAutoScanEnabled(false)
        sleeper.resumeAll()
    }

    @Test("Manual auto scan sleeper throws when sleep is canceled")
    func manualAutoScanSleeperThrowsWhenSleepIsCanceled() async {
        let sleeper = ManualAutoScanSleeper()
        let sleepTask = Task {
            try await sleeper.sleep(for: 10.0)
        }

        #expect(await sleeper.waitForSleepRequestCount(1) == [10.0])

        sleepTask.cancel()
        let result = await waitForSleepTaskResult(sleepTask, sleeper: sleeper)

        switch result {
        case .success:
            Issue.record("Expected the manual sleeper to throw CancellationError.")
        case .failure(is CancellationError):
            #expect(sleeper.pendingSleepRequestCount == 0)
        case let .failure(error):
            Issue.record("Unexpected manual sleeper error: \(error)")
        }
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

    private func makeDefaults(defaultAutoScanEnabled: Bool = false, autoScanInterval: Double? = nil) -> UserDefaults {
        let suiteName = "BeaconTraceScanStoreTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        defaults.set(defaultAutoScanEnabled, forKey: "defaultAutoScanEnabled")
        if let autoScanInterval {
            defaults.set(autoScanInterval, forKey: "autoScanIntervalSeconds")
        }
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

private struct FailingScanner: WiFiScanning {
    let error: ScanError
    let recorder: ScanRecorder

    func scan() async throws -> ScanSnapshot {
        await recorder.recordScan()
        throw error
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
    private var waiters: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []

    func recordScan() {
        scanCount += 1
        let readyWaiters = waiters.filter { scanCount >= $0.count }
        waiters.removeAll { scanCount >= $0.count }
        readyWaiters.forEach { $0.continuation.resume() }
    }

    func scanCountValue() -> Int {
        scanCount
    }

    func waitForScan(count: Int = 1) async {
        if scanCount >= count {
            return
        }

        await withCheckedContinuation { continuation in
            waiters.append((count, continuation))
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
private final class ManualAutoScanSleeper: AutoScanSleeping {
    private struct SleepRequest {
        let seconds: Double
        let continuationBox: SleepContinuationBox
    }

    private var requests: [SleepRequest] = []
    private var waiters: [(count: Int, continuation: CheckedContinuation<[Double], Never>)] = []

    var sleepRequestCount: Int {
        requests.count
    }

    var pendingSleepRequestCount: Int {
        requests.filter(\.continuationBox.isPending).count
    }

    func sleep(for seconds: Double) async throws {
        let continuationBox = SleepContinuationBox()

        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                requests.append(SleepRequest(seconds: seconds, continuationBox: continuationBox))
                resumeReadyWaiters()
                continuationBox.setContinuation(continuation)
            }
        } onCancel: {
            continuationBox.cancel()
        }
    }

    func waitForSleepRequestCount(_ count: Int) async -> [Double] {
        if requests.count >= count {
            return requests.map(\.seconds)
        }

        return await withCheckedContinuation { continuation in
            waiters.append((count, continuation))
        }
    }

    func resumeSleepRequest(at index: Int) {
        guard requests.indices.contains(index) else {
            return
        }

        requests[index].continuationBox.resume()
    }

    func resumeAll() {
        for index in requests.indices {
            resumeSleepRequest(at: index)
        }
    }

    private func resumeReadyWaiters() {
        let readyWaiters = waiters.filter { requests.count >= $0.count }
        waiters.removeAll { requests.count >= $0.count }
        let seconds = requests.map(\.seconds)
        readyWaiters.forEach { $0.continuation.resume(returning: seconds) }
    }
}

private final class SleepContinuationBox: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Void, Error>?
    private var isCanceled = false

    var isPending: Bool {
        lock.lock()
        defer { lock.unlock() }
        return continuation != nil
    }

    func setContinuation(_ newContinuation: CheckedContinuation<Void, Error>) {
        lock.lock()
        if isCanceled {
            lock.unlock()
            newContinuation.resume(throwing: CancellationError())
            return
        }

        continuation = newContinuation
        lock.unlock()
    }

    func resume() {
        let continuation = takeContinuation()
        continuation?.resume()
    }

    func cancel() {
        lock.lock()
        isCanceled = true
        let continuation = continuation
        self.continuation = nil
        lock.unlock()

        continuation?.resume(throwing: CancellationError())
    }

    private func takeContinuation() -> CheckedContinuation<Void, Error>? {
        lock.lock()
        defer { lock.unlock() }
        let continuation = continuation
        self.continuation = nil
        return continuation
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

private func waitForScan(_ recorder: ScanRecorder, count: Int = 1) async -> Bool {
    await withTaskGroup(of: Bool.self) { group in
        group.addTask {
            await recorder.waitForScan(count: count)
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

@MainActor
private func waitForAutoScanPhase(_ store: ScanStore, _ phase: AutoScanLoopPhase) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now + .seconds(1)

    while clock.now < deadline {
        if store.autoScanLoopPhase == phase {
            return true
        }

        try? await Task.sleep(for: .milliseconds(10))
    }

    return false
}

@MainActor
private func waitForScanFailure(_ store: ScanStore) async -> Bool {
    for _ in 0..<50 {
        if case .failed = store.scanState {
            return true
        }

        try? await Task.sleep(for: .milliseconds(20))
    }

    return false
}

@MainActor
private func waitForSleepTaskResult(
    _ task: Task<Void, Error>,
    sleeper: ManualAutoScanSleeper
) async -> Result<Void, any Error> {
    await withTaskGroup(of: Result<Void, any Error>?.self) { group in
        group.addTask {
            do {
                try await task.value
                return .success(())
            } catch {
                return .failure(error)
            }
        }
        group.addTask {
            try? await Task.sleep(for: .milliseconds(200))
            return nil
        }

        guard let firstResult = await group.next() else {
            group.cancelAll()
            return .failure(CancellationError())
        }

        if let firstResult {
            group.cancelAll()
            return firstResult
        }

        sleeper.resumeAll()
        let secondResult = await group.next()
        group.cancelAll()
        if let secondResult, let secondResult {
            return secondResult
        }

        return .failure(CancellationError())
    }
}
