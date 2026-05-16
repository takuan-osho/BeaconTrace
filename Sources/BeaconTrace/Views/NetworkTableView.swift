import BeaconTraceCore
import SwiftUI

struct NetworkTableView: View {
    let networks: [WiFiNetwork]
    @State private var sortOrder = [KeyPathComparator(\SignalRowModel.rssi, order: .reverse)]

    private var rows: [SignalRowModel] {
        AnalysisSurfaceModel(networks: networks).signalRows
    }

    private var sortedRows: [SignalRowModel] {
        rows.sorted(using: sortOrder)
    }

    var body: some View {
        Table(sortedRows, sortOrder: $sortOrder) {
            TableColumn("SSID", value: \.displayName) { row in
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
            TableColumn("BSSID", value: \.bssid) { row in
                Text(row.bssid)
                    .foregroundStyle(.secondary)
            }
            TableColumn("Signal", value: \.signalPercentage) { row in
                SignalQualityCell(quality: row.quality, rssi: row.rssi)
            }
            TableColumn("RSSI", value: \.rssi) { row in
                Text(row.rssi, format: .number)
            }
            TableColumn("Band", value: \.bandName) { row in
                Text(row.bandName)
            }
            TableColumn("Channel", value: \.channel) { row in
                Text(row.channel, format: .number)
            }
            TableColumn("Width", value: \.widthSortValue) { row in
                Text(row.widthDescription)
            }
            TableColumn("Security", value: \.security) { row in
                Text(row.security)
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.secondary.opacity(0.12), in: .rect(cornerRadius: 4))
            }
            TableColumn("Connected", value: \.connectedSortValue) { row in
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
                .accessibilityHidden(true)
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
