import BeaconTraceCore
import SwiftUI

struct NetworkTableView: View {
    let networks: [WiFiNetwork]

    var body: some View {
        Table(networks) {
            TableColumn("SSID") { network in
                Text(network.ssid ?? "(hidden)")
            }
            TableColumn("BSSID") { network in
                Text(network.bssid?.value ?? "(unavailable)")
                    .foregroundStyle(.secondary)
            }
            TableColumn("RSSI") { network in
                Text(network.rssi, format: .number)
            }
            TableColumn("Band") { network in
                Text(network.channel.band.rawValue)
            }
            TableColumn("Channel") { network in
                Text(network.channel.primary, format: .number)
            }
            TableColumn("Width") { network in
                Text(network.channel.widthMHz.map { "\($0) MHz" } ?? "Unknown")
            }
            TableColumn("Security") { network in
                Text(network.security.displayName)
            }
            TableColumn("Connected") { network in
                Image(systemName: network.isConnected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(network.isConnected ? .green : .secondary)
            }
        }
    }
}
