import BeaconTraceCore
import SwiftUI

struct NetworkTableView: View {
    let networks: [WiFiNetwork]

    private var rows: [SignalRowModel] {
        AnalysisSurfaceModel(networks: networks).signalRows
    }

    var body: some View {
        Table(rows) {
            TableColumn("SSID") { row in
                HStack {
                    Text(row.displayName)
                    if row.isConnected {
                        Text("Connected")
                            .font(.caption)
                            .bold()
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.green.opacity(0.2), in: .capsule)
                            .foregroundStyle(.green)
                    }
                }
            }
            TableColumn("BSSID") { row in
                Text(row.bssid)
                    .foregroundStyle(.secondary)
            }
            TableColumn("Signal") { row in
                SignalQualityCell(quality: row.quality, rssi: row.rssi)
            }
            TableColumn("RSSI") { row in
                Text(row.rssi, format: .number)
            }
            TableColumn("Band") { row in
                Text(row.band.rawValue)
            }
            TableColumn("Channel") { row in
                Text(row.channel, format: .number)
            }
            TableColumn("Width") { row in
                Text(row.widthMHz.map { "\($0) MHz" } ?? "Unknown")
            }
            TableColumn("Security") { row in
                Text(row.security)
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.secondary.opacity(0.12), in: .rect(cornerRadius: 4))
            }
            TableColumn("Connected") { row in
                Image(systemName: row.isConnected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(row.isConnected ? .green : .secondary)
            }
        }
    }
}

private struct SignalQualityCell: View {
    let quality: SignalQuality
    let rssi: Int

    var body: some View {
        HStack {
            ProgressView(value: Double(quality.percentage), total: 100)
                .tint(color)
                .frame(width: 72)
            Text(quality.percentage, format: .number)
                + Text("%")
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Signal quality")
        .accessibilityValue("\(quality.percentage) percent, \(rssi) dBm")
    }

    private var color: Color {
        switch quality.category {
        case .excellent:
            .green
        case .good:
            .blue
        case .fair:
            .orange
        case .poor:
            .red
        }
    }
}
