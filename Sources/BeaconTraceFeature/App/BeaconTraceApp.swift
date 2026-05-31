import AppKit
import BeaconTraceCore
import SwiftUI

public struct BeaconTraceAppScene: Scene {
    @State private var settingsStore: SettingsStore
    @State private var scanStore: ScanStore

    public init() {
        let launchMode = Self.launchMode()
        let settingsStore = SettingsStore(synchronizesLocalizationBridge: true)
        let locationPermissionService: any LocationPermissionProviding
        let startsAuthorized: Bool

        switch launchMode {
        case .normal:
            locationPermissionService = LocationPermissionService()
            startsAuthorized = false
        case .fixture:
            locationPermissionService = LocationPermissionService()
            startsAuthorized = true
        case .simulatedLocationDenied:
            locationPermissionService = StaticLocationPermissionService(state: .denied)
            startsAuthorized = false
        }

        _settingsStore = State(initialValue: settingsStore)
        _scanStore = State(
            initialValue: ScanStore(
                scanner: launchMode.scanner,
                settingsStore: settingsStore,
                locationPermissionService: locationPermissionService,
                startsAuthorized: startsAuthorized
            )
        )

        Self.activateApplication()
    }

    public var body: some Scene {
        WindowGroup("BeaconTrace", id: "beacontrace-main") {
            ContentView(store: scanStore, settingsStore: settingsStore)
                .frame(minWidth: 900, minHeight: 600)
                .environment(\.locale, settingsStore.appLocale)
        }
        .windowStyle(.titleBar)
        .defaultSize(width: 1_200, height: 760)
        .defaultPosition(.center)

        Settings {
            SettingsView(store: scanStore, settingsStore: settingsStore)
                .environment(\.locale, settingsStore.appLocale)
        }
    }

    private static func launchMode() -> LaunchMode {
        if ProcessInfo.processInfo.arguments.contains("--simulate-location-denied") {
            return .simulatedLocationDenied
        }
        if ProcessInfo.processInfo.environment["BEACONTRACE_SIMULATE_LOCATION_DENIED"] == "1" {
            return .simulatedLocationDenied
        }
        if ProcessInfo.processInfo.arguments.contains("--fixture-mode") {
            return .fixture
        }
        if ProcessInfo.processInfo.environment["BEACONTRACE_FIXTURE_MODE"] == "1" {
            return .fixture
        }
        if (Bundle.main.object(forInfoDictionaryKey: "BeaconTraceFixtureMode") as? Bool) == true {
            return .fixture
        }
        if Bundle.main.url(forResource: "fixture-mode", withExtension: nil) != nil {
            return .fixture
        }
        if FileManager.default.fileExists(atPath: Bundle.main.bundlePath + "/Contents/Resources/fixture-mode")
            || FileManager.default.fileExists(atPath: "/tmp/beacontrace-fixture-mode")
        {
            return .fixture
        }
        return .normal
    }

    private static func activateApplication() {
        let application = NSApplication.shared
        application.setActivationPolicy(.regular)
        application.activate(ignoringOtherApps: true)
    }
}

private enum LaunchMode {
    case normal
    case fixture
    case simulatedLocationDenied

    var scanner: any WiFiScanning {
        switch self {
        case .normal:
            CoreWLANScanner()
        case .fixture, .simulatedLocationDenied:
            FixtureWiFiScanner()
        }
    }
}

@MainActor
private final class StaticLocationPermissionService: LocationPermissionProviding {
    let authorizationState: LocationAuthorizationState
    var onAuthorizationChange: (@MainActor (LocationAuthorizationState) -> Void)?

    init(state: LocationAuthorizationState) {
        authorizationState = state
    }

    func requestAuthorization() {
        onAuthorizationChange?(authorizationState)
    }
}
