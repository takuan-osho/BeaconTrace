import BeaconTraceCore
import SwiftUI

struct ContentView: View {
    @Bindable var store: ScanStore
    @Bindable var settingsStore: SettingsStore

    private var appLanguage: AppLanguage {
        settingsStore.appLanguage
    }

    private var privacyContext: PrivacyDisplayContext {
        PrivacyDisplayContext(
            mode: settingsStore.privacyModeEnabled ? .privacy : .standard,
            networks: store.latestSnapshot.networks,
            protectedBSSIDLabel: L10n.string(.protectedIdentifier),
            aliasLabel: L10n.networkAlias
        )
    }

    var body: some View {
        NavigationSplitView {
            SidebarView(
                store: store,
                privacyModeEnabled: settingsStore.privacyModeEnabled,
                appLanguage: settingsStore.appLanguage
            )
        } detail: {
            VStack(alignment: .leading) {
                ScanToolbarView(store: store, settingsStore: settingsStore)
                if settingsStore.privacyModeEnabled {
                    PrivacyModeBanner()
                }
                SummaryMetricsView(summary: store.summary, privacyModeEnabled: settingsStore.privacyModeEnabled)

                ScrollView {
                    VStack(alignment: .leading) {
                        AnalyzerChartsView(
                            signalNetworks: store.filteredNetworks,
                            channelOccupancyNetworks: store.channelOccupancyNetworks,
                            isScanning: store.scanState == .scanning,
                            selectedFilterBand: store.filterState.selectedBand,
                            syncsChannelBandWithSidebar: settingsStore.syncChannelOccupancyBandWithSidebar,
                            privacyContext: privacyContext,
                            appLanguage: appLanguage
                        )
                        Divider()
                        NetworkTableView(
                            networks: store.filteredNetworks,
                            privacyContext: privacyContext,
                            appLanguage: appLanguage
                        )
                            .frame(minHeight: 260)
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }
            }
            .padding()
            .safeAreaInset(edge: .top) {
                Color.clear.frame(height: 28)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

private struct PrivacyModeBanner: View {
    var body: some View {
        Label {
            Text(.privacyModeOn)
        } icon: {
            Image(systemName: "shield.lefthalf.filled")
        }
            .font(.caption)
            .bold()
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.secondary.opacity(0.12), in: .capsule)
            .accessibilityLabel(L10n.string(.privacyModeOn))
            .help(L10n.string(.privacyModeDescription))
    }
}
