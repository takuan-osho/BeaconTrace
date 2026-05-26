import BeaconTraceCore
import SwiftUI

struct SidebarView: View {
    @Bindable var store: ScanStore
    let privacyModeEnabled: Bool
    let appLanguage: AppLanguage

    var body: some View {
        SidebarListContent(store: store, privacyModeEnabled: privacyModeEnabled, appLanguage: appLanguage)
    }
}

private struct SidebarListContent: View {
    @Bindable var store: ScanStore
    let privacyModeEnabled: Bool
    let appLanguage: AppLanguage

    var body: some View {
        if privacyModeEnabled {
            SidebarList(store: store, privacyModeEnabled: privacyModeEnabled, appLanguage: appLanguage)
                .safeAreaInset(edge: .top) {
                    PrivacySearchDisabledField()
                }
                .help(L10n.string(.privacySearchDisabledDescription))
                .accessibilityHint(L10n.string(.privacySearchDisabledDescription))
        } else {
            SidebarList(store: store, privacyModeEnabled: privacyModeEnabled, appLanguage: appLanguage)
                .searchable(text: $store.filterState.query, prompt: Text(.ssidOrBSSID))
        }
    }
}

private struct PrivacySearchDisabledField: View {
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            Text(.ssidOrBSSID)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(.quaternary, in: .rect(cornerRadius: 6))
        .padding(.horizontal, 8)
        .padding(.top, 24)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(L10n.string(.ssidOrBSSID))
        .accessibilityValue(L10n.string(.privacySearchDisabledDescription))
        .accessibilityAddTraits(.isStaticText)
        .help(L10n.string(.privacySearchDisabledDescription))
    }
}

private struct SidebarList: View {
    @Bindable var store: ScanStore
    let privacyModeEnabled: Bool
    let appLanguage: AppLanguage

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
                .id(appLanguage)
            } header: {
                Text(.bands)
            }

            Section {
                Picker(selection: $store.filterState.selectedSecurity) {
                    Text(.all).tag(nil as SecurityKind?)
                    ForEach(store.securityOptions, id: \.self) { security in
                        Text(L10n.securityDisplayName(security)).tag(security as SecurityKind?)
                    }
                } label: {
                    Text(.security)
                }
                .pickerStyle(.inline)
                .labelsHidden()
                .id(appLanguage)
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
        case .failed(let failure):
            failure.localizedDescription(language: appLanguage)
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
