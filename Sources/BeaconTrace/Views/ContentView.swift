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
                AnalyzerChartsView(
                    signalNetworks: store.filteredNetworks,
                    channelOccupancyNetworks: store.channelOccupancyNetworks,
                    selectedFilterBand: store.filterState.selectedBand,
                    syncsChannelBandWithSidebar: settingsStore.syncChannelOccupancyBandWithSidebar
                )
                Divider()
                NetworkTableView(networks: store.filteredNetworks)
                    .frame(minHeight: 260)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}
