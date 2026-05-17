import SwiftUI

struct ContentView: View {
    @Bindable var store: ScanStore
    @Bindable var settingsStore: SettingsStore

    var body: some View {
        NavigationSplitView {
            SidebarView(store: store)
        } detail: {
            VStack(alignment: .leading) {
                ScanToolbarView(store: store, settingsStore: settingsStore)
                SummaryMetricsView(summary: store.summary)

                ScrollView {
                    VStack(alignment: .leading) {
                        AnalyzerChartsView(
                            signalNetworks: store.filteredNetworks,
                            channelOccupancyNetworks: store.channelOccupancyNetworks,
                            isScanning: store.scanState == .scanning,
                            selectedFilterBand: store.filterState.selectedBand,
                            syncsChannelBandWithSidebar: settingsStore.syncChannelOccupancyBandWithSidebar
                        )
                        Divider()
                        NetworkTableView(networks: store.filteredNetworks)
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
