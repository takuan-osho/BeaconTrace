import BeaconTraceCore
import Foundation
import SwiftUI

public struct BeaconTraceContentPreview: View {
    @State private var settingsStore: SettingsStore
    @State private var scanStore: ScanStore

    public init() {
        let stores = Self.makeStores()
        _settingsStore = State(initialValue: stores.settingsStore)
        _scanStore = State(initialValue: stores.scanStore)
    }

    public var body: some View {
        ContentView(store: scanStore, settingsStore: settingsStore)
            .frame(width: 1_200, height: 760)
            .environment(\.locale, settingsStore.appLocale)
            .task {
                guard scanStore.latestSnapshot.networks.isEmpty else {
                    return
                }
                if let snapshot = try? await FixtureWiFiScanner().scan() {
                    scanStore.latestSnapshot = snapshot
                }
            }
    }

    private static func makeStores() -> (settingsStore: SettingsStore, scanStore: ScanStore) {
        let suiteName = "com.takuan-osho.BeaconTrace.preview"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defaults.removePersistentDomain(forName: suiteName)
        let settingsStore = SettingsStore(defaults: defaults)
        let scanStore = ScanStore(
            scanner: FixtureWiFiScanner(),
            settingsStore: settingsStore,
            locationPermissionService: PreviewLocationPermissionService(),
            startsAuthorized: true
        )
        return (settingsStore, scanStore)
    }
}

@MainActor
private final class PreviewLocationPermissionService: LocationPermissionProviding {
    var authorizationState: LocationAuthorizationState = .authorized
    var onAuthorizationChange: (@MainActor (LocationAuthorizationState) -> Void)?

    func requestAuthorization() {}
}
