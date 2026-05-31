import SwiftUI

struct SummaryMetricsView: View {
    let summary: ScanSummary
    let privacyModeEnabled: Bool

    var body: some View {
        HStack {
            MetricView(title: .networks, value: L10n.integer(summary.totalNetworks))
            if !privacyModeEnabled {
                MetricView(title: .connected, value: L10n.integer(summary.connectedNetworks))
            }
            MetricView(title: .strongestRSSI, value: strongestRSSI)
            MetricView(title: .lastScan, value: lastScan)
        }
    }

    private var strongestRSSI: String {
        summary.strongestRSSI.map { L10n.dbmValue($0) } ?? L10n.string(.notAvailable)
    }

    private var lastScan: String {
        guard summary.scannedAt.timeIntervalSince1970 > 0 else {
            return L10n.string(.notAvailable)
        }

        return L10n.time(summary.scannedAt)
    }
}

private struct MetricView: View {
    let title: LocalizedStringResource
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
