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
            TableColumn(L10n.string(.ssid), value: \.displayName) { row in
                HStack {
                    Text(L10n.networkDisplayName(row.displayName))
                    if row.isConnected {
                        Text(.connected)
                            .font(.caption)
                            .bold()
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.green.opacity(0.2), in: .capsule)
                            .foregroundStyle(.green)
                    }
                }
            }
            TableColumn(L10n.string(.bssid), value: \.bssid) { row in
                Text(L10n.bssidDisplayName(row.bssid))
                    .foregroundStyle(.secondary)
            }
            TableColumn(L10n.string(.signal), value: \.signalPercentage) { row in
                SignalQualityCell(quality: row.quality, rssi: row.rssi)
            }
            TableColumn(L10n.string(.rssi), value: \.rssi) { row in
                Text(row.rssi, format: .number)
            }
            TableColumn(L10n.string(.band), value: \.bandName) { row in
                Text(L10n.bandDisplayName(row.band))
            }
            TableColumn(L10n.string(.channel), value: \.channel) { row in
                Text(row.channel, format: .number)
            }
            TableColumn(L10n.string(.width), value: \.widthSortValue) { row in
                Text(L10n.widthDescription(widthMHz: row.widthMHz))
            }
            TableColumn(L10n.string(.security), value: \.security) { row in
                Text(L10n.securityDisplayName(row.security))
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.secondary.opacity(0.12), in: .rect(cornerRadius: 4))
            }
            TableColumn(L10n.string(.connected), value: \.connectedSortValue) { row in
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
            Text(L10n.percentValue(quality.percentage))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(L10n.string(.signalQuality))
        .accessibilityValue(L10n.signalAccessibilityValue(rssi: rssi, percentage: quality.percentage))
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
