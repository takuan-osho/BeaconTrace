import SwiftUI

struct ContentView: View {
    @Bindable var store: ScanStore

    var body: some View {
        NavigationSplitView {
            SidebarView(store: store)
        } detail: {
            VStack(alignment: .leading) {
                ScanToolbarView(store: store)
                SummaryMetricsView(summary: store.summary)
                AnalyzerChartsView(networks: store.filteredNetworks)
                NetworkTableView(networks: store.filteredNetworks)
            }
            .padding()
        }
    }
}
