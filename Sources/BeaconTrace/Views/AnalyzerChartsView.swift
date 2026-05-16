import BeaconTraceCore
import Charts
import SwiftUI

struct AnalyzerChartsView: View {
    let networks: [WiFiNetwork]

    var body: some View {
        HStack {
            Chart(networks) { network in
                BarMark(
                    x: .value("Network", network.ssid ?? "(hidden)"),
                    y: .value("RSSI", network.rssi)
                )
                .foregroundStyle(network.isConnected ? .green : .blue)
            }
            .chartYScale(domain: -100 ... -20)
            .frame(minHeight: 180)

            Chart(networks) { network in
                if let block = network.channel.block {
                    RectangleMark(
                        xStart: .value("Start", block.lowerBound),
                        xEnd: .value("End", block.upperBound),
                        y: .value("RSSI", network.rssi),
                        height: .fixed(8)
                    )
                    .foregroundStyle(by: .value("Band", network.channel.band.rawValue))
                }
            }
            .frame(minHeight: 180)
        }
    }
}
