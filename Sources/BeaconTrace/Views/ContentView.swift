import BeaconTraceCore
import SwiftUI

struct ContentView: View {
    @Bindable var store: ScanStore
    @Bindable var settingsStore: SettingsStore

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
            SidebarView(store: store, privacyModeEnabled: settingsStore.privacyModeEnabled)
        } detail: {
            VStack(alignment: .leading) {
                ScanToolbarView(store: store, settingsStore: settingsStore)
                if settingsStore.privacyModeEnabled {
                    PrivacyModeBanner()
                }
                SummaryMetricsView(summary: store.summary)

                ScrollView {
                    VStack(alignment: .leading) {
                        AnalyzerChartsView(
                            signalNetworks: store.filteredNetworks,
                            channelOccupancyNetworks: store.channelOccupancyNetworks,
                            isScanning: store.scanState == .scanning,
                            selectedFilterBand: store.filterState.selectedBand,
                            syncsChannelBandWithSidebar: settingsStore.syncChannelOccupancyBandWithSidebar,
                            privacyContext: privacyContext
                        )
                        Divider()
                        NetworkTableView(networks: store.filteredNetworks, privacyContext: privacyContext)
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
        .onChange(of: settingsStore.privacyModeEnabled) { _, isEnabled in
            if isEnabled {
                store.clearIdentifierSearchForPrivacyMode()
            }
        }
    }
}

private struct PrivacyModeBanner: View {
    var body: some View {
        Label(L10n.string(.privacyModeOn), systemImage: "shield.lefthalf.filled")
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
