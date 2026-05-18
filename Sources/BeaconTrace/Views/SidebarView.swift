import BeaconTraceCore
import SwiftUI

struct SidebarView: View {
    @Bindable var store: ScanStore
    let privacyModeEnabled: Bool

    var body: some View {
        SidebarListContent(store: store, privacyModeEnabled: privacyModeEnabled)
    }
}

private struct SidebarListContent: View {
    @Bindable var store: ScanStore
    let privacyModeEnabled: Bool

    var body: some View {
        if privacyModeEnabled {
            SidebarList(store: store, privacyModeEnabled: privacyModeEnabled)
                .help(L10n.string(.privacySearchDisabledDescription))
                .accessibilityHint(L10n.string(.privacySearchDisabledDescription))
        } else {
            SidebarList(store: store, privacyModeEnabled: privacyModeEnabled)
                .searchable(text: $store.filterState.query, prompt: Text(.ssidOrBSSID))
        }
    }
}

private struct SidebarList: View {
    @Bindable var store: ScanStore
    let privacyModeEnabled: Bool

    var body: some View {
        List {
            Section {
                Label(statusText, systemImage: statusIcon)
                Text(L10n.locationStatus(locationText))
                    .foregroundStyle(.secondary)

                if store.locationState != .authorized {
                    Button(L10n.string(.allowLocation), systemImage: "location") {
                        store.requestLocationPermission()
                    }
                }
            } header: {
                Text(.status)
            }

            if privacyModeEnabled {
                Section {
                    Text(.privacySearchDisabledDescription)
                        .foregroundStyle(.secondary)
                } header: {
                    Text(.privacyMode)
                }
            }

            Section {
                Picker(selection: $store.filterState.selectedBand) {
                    Text(.all).tag(nil as WiFiBand?)
                    ForEach(WiFiBand.allCases.filter { $0 != .unknown }, id: \.self) { band in
                        Text(L10n.bandDisplayName(band)).tag(band as WiFiBand?)
                    }
                } label: {
                    Text(.band)
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text(.bands)
            }

            Section {
                Picker(selection: $store.filterState.selectedSecurity) {
                    Text(.all).tag(nil as String?)
                    ForEach(store.securityOptions, id: \.self) { security in
                        Text(L10n.securityDisplayName(security)).tag(security as String?)
                    }
                } label: {
                    Text(.security)
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text(.security)
            }
        }
        .navigationTitle(L10n.string(.appName))
        .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 320)
        .safeAreaInset(edge: .top) {
            Color.clear.frame(height: 24)
        }
    }

    private var statusText: String {
        switch store.scanState {
        case .idle:
            store.latestSnapshot.networks.isEmpty ? L10n.string(.noScanYet) : L10n.string(.ready)
        case .scanning:
            L10n.string(.scanning)
        case .permissionRequired:
            L10n.string(.permissionRequired)
        case .failed(let message):
            message
        }
    }

    private var statusIcon: String {
        switch store.scanState {
        case .idle:
            "wifi"
        case .scanning:
            "arrow.clockwise"
        case .permissionRequired:
            "location.slash"
        case .failed:
            "exclamationmark.triangle"
        }
    }

    private var locationText: String {
        switch store.locationState {
        case .notDetermined:
            L10n.string(.locationNotDetermined)
        case .authorized:
            L10n.string(.locationAuthorized)
        case .denied:
            L10n.string(.locationDenied)
        case .restricted:
            L10n.string(.locationRestricted)
        case .unknown:
            L10n.string(.locationUnknown)
        }
    }
}
