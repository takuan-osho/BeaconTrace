import BeaconTraceCore
import Foundation
import Observation

enum ScanState: Equatable {
    case idle
    case scanning
    case permissionRequired
    case failed(String)
}

@Observable
@MainActor
final class ScanStore {
    var latestSnapshot = ScanSnapshot.empty
    var scanState: ScanState = .idle
    var locationState: LocationAuthorizationState
    var filterState = FilterState()
    var isAutoScanEnabled = false

    @ObservationIgnored private let scanner: any WiFiScanning
    @ObservationIgnored private let settingsStore: SettingsStore
    @ObservationIgnored private let scheduler = ScanScheduler()
    @ObservationIgnored private let locationPermissionService: LocationPermissionService
    @ObservationIgnored private let ignoresLocationAuthorizationChanges: Bool
    @ObservationIgnored private var scanTask: Task<Void, Never>?
    @ObservationIgnored private var autoScanTask: Task<Void, Never>?

    init(
        scanner: any WiFiScanning,
        settingsStore: SettingsStore,
        locationPermissionService: LocationPermissionService,
        startsAuthorized: Bool = false
    ) {
        self.scanner = scanner
        self.settingsStore = settingsStore
        self.locationPermissionService = locationPermissionService
        self.ignoresLocationAuthorizationChanges = startsAuthorized
        self.locationState = startsAuthorized ? .authorized : locationPermissionService.authorizationState
        self.isAutoScanEnabled = settingsStore.defaultAutoScanEnabled

        locationPermissionService.onAuthorizationChange = { [weak self] state in
            guard self?.ignoresLocationAuthorizationChanges == false else {
                return
            }
            self?.locationState = state
            if state == .authorized, self?.scanState == .permissionRequired {
                self?.scanNow()
            }
        }

        if isAutoScanEnabled {
            startAutoScan()
        }
    }

    var filteredNetworks: [WiFiNetwork] {
        latestSnapshot.networks.filter { filterState.matches($0) }
    }

    var securityOptions: [String] {
        Array(Set(latestSnapshot.networks.map(\.security.displayName))).sorted()
    }

    var summary: ScanSummary {
        ScanSummary(networks: filteredNetworks, scannedAt: latestSnapshot.scannedAt)
    }

    func scanNow() {
        guard scanState != .scanning else {
            return
        }

        if locationState == .notDetermined {
            scanState = .permissionRequired
            locationPermissionService.requestAuthorization()
            return
        }

        guard locationState == .authorized else {
            scanState = .permissionRequired
            return
        }

        scanTask?.cancel()
        scanTask = Task {
            await runScan()
        }
    }

    func requestLocationPermission() {
        locationPermissionService.requestAuthorization()
    }

    func toggleAutoScan() {
        setAutoScanEnabled(!isAutoScanEnabled)
    }

    func setAutoScanEnabled(_ isEnabled: Bool) {
        isAutoScanEnabled = isEnabled

        if isEnabled {
            startAutoScan()
        } else {
            autoScanTask?.cancel()
            autoScanTask = nil
        }
    }

    func exportCSV() {
        let exporter = CSVExportService()
        exporter.export(networks: filteredNetworks, redactsSensitiveIdentifiers: true)
    }

    private func startAutoScan() {
        autoScanTask?.cancel()
        autoScanTask = Task {
            while !Task.isCancelled {
                scanNow()
                try? await Task.sleep(for: .seconds(settingsStore.autoScanIntervalSeconds))
            }
        }
    }

    private func runScan() async {
        scanState = .scanning

        do {
            latestSnapshot = try await scheduler.scan(using: scanner)
            scanState = .idle
        } catch let error as ScanError {
            scanState = .failed(error.description)
        } catch {
            scanState = .failed(String(describing: error))
        }
    }
}
