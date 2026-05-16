import SwiftUI

struct SummaryMetricsView: View {
    let summary: ScanSummary

    var body: some View {
        Grid(alignment: .leading) {
            GridRow {
                MetricView(title: "Networks", value: summary.totalNetworks.formatted(.number))
                MetricView(title: "Connected", value: summary.connectedNetworks.formatted(.number))
                MetricView(title: "Strongest RSSI", value: strongestRSSI)
                MetricView(title: "Last Scan", value: lastScan)
            }
        }
    }

    private var strongestRSSI: String {
        summary.strongestRSSI.map { "\($0) dBm" } ?? "N/A"
    }

    private var lastScan: String {
        guard summary.scannedAt.timeIntervalSince1970 > 0 else {
            return "N/A"
        }

        return summary.scannedAt.formatted(date: .omitted, time: .standard)
    }
}

private struct MetricView: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3)
                .bold()
        }
        .frame(minWidth: 120, alignment: .leading)
        .padding()
        .background(.quaternary, in: .rect(cornerRadius: 8))
    }
}
