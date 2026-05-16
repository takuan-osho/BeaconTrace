import BeaconTraceCore
import Charts
import SwiftUI

struct AnalyzerChartsView: View {
    let networks: [WiFiNetwork]

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading) {
                Text("Strongest Signals")
                    .font(.headline)

                Chart(strongestNetworks) { network in
                    BarMark(
                        x: .value("RSSI dBm", network.rssi),
                        y: .value("Network", displayName(for: network))
                    )
                    .foregroundStyle(network.isConnected ? .green : .blue)
                }
                .chartXScale(domain: -100 ... -20)
                .chartXAxisLabel("RSSI (dBm)")
                .frame(height: 220)
            }
            .chartPanelStyle()

            VStack(alignment: .leading) {
                Text("Channel Occupancy")
                    .font(.headline)

                Chart(networksWithChannelBlocks) { network in
                    if let block = network.channel.block {
                        RectangleMark(
                            xStart: .value("Start Channel", block.lowerBound),
                            xEnd: .value("End Channel", block.upperBound),
                            y: .value("Band", network.channel.band.rawValue),
                            height: .fixed(14)
                        )
                        .foregroundStyle(by: .value("Band", network.channel.band.rawValue))
                    }
                }
                .chartXAxisLabel("Channel")
                .frame(height: 220)
            }
            .chartPanelStyle()
        }
    }

    private var strongestNetworks: [WiFiNetwork] {
        Array(networks.sorted { $0.rssi > $1.rssi }.prefix(8))
    }

    private var networksWithChannelBlocks: [WiFiNetwork] {
        networks.filter { $0.channel.block != nil }
    }

    private func displayName(for network: WiFiNetwork) -> String {
        network.ssid ?? network.bssid?.value ?? "(hidden)"
    }
}

private extension View {
    func chartPanelStyle() -> some View {
        self
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(.quaternary, in: .rect(cornerRadius: 8))
    }
}
