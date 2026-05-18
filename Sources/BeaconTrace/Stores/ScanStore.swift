import BeaconTraceCore
import Foundation
import Observation
import OSLog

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
    @ObservationIgnored private let locationPermissionService: any LocationPermissionProviding
    @ObservationIgnored private let ignoresLocationAuthorizationChanges: Bool
    @ObservationIgnored private let logger = Logger(subsystem: "com.takuan-osho.BeaconTrace", category: "scan-store")
    @ObservationIgnored private var scanTask: Task<Void, Never>?
    @ObservationIgnored private var autoScanTask: Task<Void, Never>?

    init(
        scanner: any WiFiScanning,
        settingsStore: SettingsStore,
        locationPermissionService: any LocationPermissionProviding,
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

            if state == .authorized {
                if self?.isAutoScanEnabled == true {
                    self?.startAutoScan()
                } else if self?.scanState == .permissionRequired {
                    self?.scanNow()
                }
            } else {
                self?.stopAutoScanTask()
                self?.scanState = .permissionRequired
            }
        }

        switch AutoScanStartupPolicy.action(
            defaultAutoScanEnabled: isAutoScanEnabled,
            locationState: locationState
        ) {
        case .leaveIdle:
            break
        case .startAutoScan:
            startAutoScan()
        case .requirePermission:
            scanState = .permissionRequired
        }
    }

    var filteredNetworks: [WiFiNetwork] {
        if settingsStore.privacyModeEnabled {
            return latestSnapshot.networks.filter { filterState.matchesIgnoringIdentifierQuery($0) }
        }

        return latestSnapshot.networks.filter { filterState.matches($0) }
    }

    var channelOccupancyNetworks: [WiFiNetwork] {
        if settingsStore.privacyModeEnabled {
            return latestSnapshot.networks.filter { filterState.matchesIgnoringBandAndIdentifierQuery($0) }
        }

        return latestSnapshot.networks.filter { filterState.matchesIgnoringBand($0) }
    }

    var securityOptions: [SecurityKind] {
        Array(Set(latestSnapshot.networks.map(\.security.kind)))
            .sorted(by: SecurityKind.areInSortOrder)
    }

    var summary: ScanSummary {
        ScanSummary(networks: filteredNetworks, scannedAt: latestSnapshot.scannedAt)
    }

    func scanNow() {
        scanTask?.cancel()
        scanTask = Task {
            await runScanIfAuthorized(requestsPermission: true)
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
            if locationState == .notDetermined {
                scanState = .permissionRequired
                locationPermissionService.requestAuthorization()
            }
            startAutoScan()
        } else {
            stopAutoScanTask()
        }
    }

    func exportCSV() {
        let exporter = CSVExportService()
        exporter.export(networks: filteredNetworks, redactsSensitiveIdentifiers: true)
    }

    func setPrivacyModeEnabled(_ isEnabled: Bool) {
        if isEnabled {
            clearIdentifierSearchForPrivacyMode()
        }

        settingsStore.privacyModeEnabled = isEnabled
    }

    func clearIdentifierSearchForPrivacyMode() {
        filterState.query = ""
    }

    private func startAutoScan() {
        stopAutoScanTask()
        autoScanTask = Task {
            while !Task.isCancelled {
                await runScanIfAuthorized(requestsPermission: false)
                try? await Task.sleep(for: .seconds(settingsStore.autoScanIntervalSeconds))
            }
        }
    }

    private func stopAutoScanTask() {
        autoScanTask?.cancel()
        autoScanTask = nil
        scanTask?.cancel()
        scanTask = nil
    }

    private func runScanIfAuthorized(requestsPermission: Bool) async {
        guard scanState != .scanning else {
            return
        }

        if locationState == .notDetermined {
            scanState = .permissionRequired
            if requestsPermission {
                locationPermissionService.requestAuthorization()
            }
            return
        }

        guard locationState == .authorized else {
            scanState = .permissionRequired
            return
        }

        await runScan()
    }

    private func runScan() async {
        scanState = .scanning

        do {
            let snapshot = try await scheduler.scan(using: scanner)
            guard !Task.isCancelled, locationState == .authorized else {
                return
            }
            latestSnapshot = snapshot
            scanState = .idle
        } catch is CancellationError {
            return
        } catch let error as ScanError {
            guard !Task.isCancelled, locationState == .authorized else {
                return
            }
            scanState = .failed(L10n.scanErrorDescription(error))
        } catch {
            guard !Task.isCancelled, locationState == .authorized else {
                return
            }
            logger.error("Unexpected Wi-Fi scan error: \(String(describing: error), privacy: .private)")
            scanState = .failed(L10n.string(.scanErrorUnexpected))
        }
    }
}
