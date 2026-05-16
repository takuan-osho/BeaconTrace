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
                Divider()
                NetworkTableView(networks: store.filteredNetworks)
                    .frame(minHeight: 260)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}
