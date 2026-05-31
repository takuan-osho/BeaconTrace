import AppKit
import SwiftUI

public struct BeaconTraceAppScene: Scene {
    @State private var settingsStore: SettingsStore
    @State private var scanStore: ScanStore

    public init() {
        let usesFixtures = Self.usesFixtures()
        let settingsStore = SettingsStore(synchronizesLocalizationBridge: true)
        _settingsStore = State(initialValue: settingsStore)
        _scanStore = State(
            initialValue: ScanStore(
                scanner: usesFixtures ? FixtureWiFiScanner() : CoreWLANScanner(),
                settingsStore: settingsStore,
                locationPermissionService: LocationPermissionService(),
                startsAuthorized: usesFixtures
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

    private static func usesFixtures() -> Bool {
        if ProcessInfo.processInfo.arguments.contains("--fixture-mode") {
            return true
        }
        if ProcessInfo.processInfo.environment["BEACONTRACE_FIXTURE_MODE"] == "1" {
            return true
        }
        if (Bundle.main.object(forInfoDictionaryKey: "BeaconTraceFixtureMode") as? Bool) == true {
            return true
        }
        if Bundle.main.url(forResource: "fixture-mode", withExtension: nil) != nil {
            return true
        }
        return FileManager.default.fileExists(atPath: Bundle.main.bundlePath + "/Contents/Resources/fixture-mode")
            || FileManager.default.fileExists(atPath: "/tmp/beacontrace-fixture-mode")
    }

    private static func activateApplication() {
        let application = NSApplication.shared
        application.setActivationPolicy(.regular)
        application.activate(ignoringOtherApps: true)
    }
}
