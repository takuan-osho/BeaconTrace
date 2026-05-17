import BeaconTraceCore
import SwiftUI

struct SidebarView: View {
    @Bindable var store: ScanStore

    var body: some View {
        List {
            Section("Status") {
                Label(statusText, systemImage: statusIcon)
                Text("Location: \(locationText)")
                    .foregroundStyle(.secondary)

                if store.locationState != .authorized {
                    Button("Allow Location", systemImage: "location") {
                        store.requestLocationPermission()
                    }
                }
            }

            Section("Bands") {
                Picker("Band", selection: $store.filterState.selectedBand) {
                    Text("All").tag(nil as WiFiBand?)
                    ForEach(WiFiBand.allCases.filter { $0 != .unknown }, id: \.self) { band in
                        Text(band.rawValue).tag(band as WiFiBand?)
                    }
                }
                .pickerStyle(.inline)
            }

            Section("Security") {
                Picker("Security", selection: $store.filterState.selectedSecurity) {
                    Text("All").tag(nil as String?)
                    ForEach(store.securityOptions, id: \.self) { security in
                        Text(security).tag(security as String?)
                    }
                }
                .pickerStyle(.inline)
            }
        }
        .navigationTitle("BeaconTrace")
        .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 320)
        .safeAreaInset(edge: .top) {
            Color.clear.frame(height: 24)
        }
        .searchable(text: $store.filterState.query, prompt: "SSID or BSSID")
    }

    private var statusText: String {
        switch store.scanState {
        case .idle:
            store.latestSnapshot.networks.isEmpty ? "No scan yet" : "Ready"
        case .scanning:
            "Scanning"
        case .permissionRequired:
            "Permission required"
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
            "Not Determined"
        case .authorized:
            "Authorized"
        case .denied:
            "Denied"
        case .restricted:
            "Restricted"
        case .unknown:
            "Unknown"
        }
    }
}
