import BeaconTraceCore
import SwiftUI

struct NetworkTableView: View {
    let networks: [WiFiNetwork]
    let privacyContext: PrivacyDisplayContext
    let appLanguage: AppLanguage
    @State private var sortOrder = NetworkTableView.defaultSortOrder

    static var defaultSortOrder: [KeyPathComparator<SignalRowModel>] {
        [KeyPathComparator(\SignalRowModel.rssi, order: .reverse)]
    }

    private var rows: [SignalRowModel] {
        AnalysisSurfaceModel(networks: networks, privacyContext: privacyContext).signalRows
    }

    private var sortedRows: [SignalRowModel] {
        Self.sortedRows(rows, using: sortOrder)
    }

    static func sortedRows(
        _ rows: [SignalRowModel],
        using sortOrder: [KeyPathComparator<SignalRowModel>]
    ) -> [SignalRowModel] {
        if sortOrder == defaultSortOrder {
            return rows.sorted(by: NetworkOrdering.signalRowPrecedes)
        }

        return rows.sorted(using: sortOrder)
    }

    var body: some View {
        Table(sortedRows, sortOrder: $sortOrder) {
            TableColumn(L10n.string(.ssid), value: \.displayName) { row in
                HStack {
                    let displayName = L10n.networkDisplayName(
                        row.displayName,
                        isPlaceholder: row.displayNameIsPlaceholder
                    )
                    let helpText = privacyContext.mode == .privacy
                        ? L10n.privacyNetworkAccessibilityLabel(
                            row.displayName,
                            isPlaceholder: row.displayNameIsPlaceholder
                        )
                        : displayName
                    Text(displayName)
                        .lineLimit(1)
                        .help(helpText)
                        .accessibilityLabel(helpText)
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
            .width(min: 170, ideal: 220, max: 360)

            TableColumn(L10n.string(.bssid), value: \.bssid) { row in
                let bssidDisplayName = L10n.bssidDisplayName(row.bssid)
                let accessibilityHint = privacyContext.mode == .privacy
                    ? L10n.string(.privacyBSSIDRedactedDescription)
                    : ""
                Text(bssidDisplayName)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .help(accessibilityHint.isEmpty ? bssidDisplayName : accessibilityHint)
                    .accessibilityValue(bssidDisplayName)
                    .accessibilityHint(accessibilityHint)
            }
            .width(min: 130, ideal: 150, max: 190)

            TableColumn(L10n.string(.signal), value: \.signalPercentage) { row in
                SignalQualityCell(quality: row.quality, rssi: row.rssi)
            }
            .width(min: 110, ideal: 120, max: 150)

            TableColumn(L10n.string(.rssi), value: \.rssi) { row in
                Text(row.rssi, format: .number)
            }
            .width(min: 58, ideal: 64, max: 76)

            TableColumn(L10n.string(.band), value: \.bandName) { row in
                Text(L10n.bandDisplayName(row.band))
            }
            .width(min: 76, ideal: 82, max: 100)

            TableColumn(L10n.string(.channel), value: \.channel) { row in
                Text(row.channel, format: .number)
            }
            .width(min: 82, ideal: 92, max: 110)

            TableColumn(L10n.string(.width), value: \.widthSortValue) { row in
                Text(L10n.widthDescription(widthMHz: row.widthMHz))
            }
            .width(min: 78, ideal: 88, max: 110)

            TableColumn(L10n.string(.security), value: \.securitySortValue) { row in
                let securityName = L10n.securityDisplayName(row.security)
                let securityBadge = L10n.securityBadgeDisplayName(row.securityBadge)
                let securitySource = L10n.securitySourceBadgeDisplayName(row.securitySource)
                let securityDetail = L10n.securityTableDetailAccessibilityText(row.securityDetailEvidence)
                let securityAccessibilityValue = L10n.securityAccessibilityValue(
                    badge: row.securityBadge,
                    warnings: row.securityWarningEvidence
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(securityName)
                        .font(.caption)
                        .lineLimit(2)
                    Text(securityBadge)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    Text(securitySource)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.secondary.opacity(0.12), in: .rect(cornerRadius: 4))
                .help([securityName, securityBadge, securitySource, securityDetail].joined(separator: "\n"))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(securityName)
                .accessibilityValue([securityAccessibilityValue, securitySource].joined(separator: ", "))
                .accessibilityHint(securityDetail)
            }
            .width(min: 190, ideal: 230, max: 320)

            if privacyContext.mode == .standard {
                TableColumn(L10n.string(.connected), value: \.connectedSortValue) { row in
                    let connectionState = row.isConnected
                        ? L10n.string(.connected)
                        : L10n.string(.notConnected)
                    Image(systemName: row.isConnected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(row.isConnected ? .green : .secondary)
                        .accessibilityLabel(L10n.string(.connected))
                        .accessibilityValue(connectionState)
                        .help(connectionState)
                }
                .width(min: 70, ideal: 78, max: 90)
            }
        }
        .id(appLanguage)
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
