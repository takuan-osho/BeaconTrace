import AppKit
import SwiftUI

@main
struct BeaconTraceApp: App {
    @State private var scanStore = ScanStore(
        scanner: CoreWLANScanner(),
        locationPermissionService: LocationPermissionService()
    )

    init() {
        let application = NSApplication.shared
        application.setActivationPolicy(.regular)
        application.activate(ignoringOtherApps: true)
    }

    var body: some Scene {
        WindowGroup {
            ContentView(store: scanStore)
                .frame(minWidth: 900, minHeight: 600)
        }
        .windowStyle(.titleBar)

        Settings {
            SettingsView()
        }
    }
}
