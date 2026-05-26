import BeaconTraceCore
import Charts
import SwiftUI

struct AnalyzerChartsView: View {
    let signalNetworks: [WiFiNetwork]
    let channelOccupancyNetworks: [WiFiNetwork]
    let isScanning: Bool
    let selectedFilterBand: WiFiBand?
    let syncsChannelBandWithSidebar: Bool
    let privacyContext: PrivacyDisplayContext
    let appLanguage: AppLanguage
    @State private var selectedChannelBand: WiFiBand = .twoPointFourGHz

    private var signalModel: AnalysisSurfaceModel {
        AnalysisSurfaceModel(networks: signalNetworks, privacyContext: privacyContext)
    }

    private var channelOccupancyModel: AnalysisSurfaceModel {
        AnalysisSurfaceModel(networks: channelOccupancyNetworks, privacyContext: privacyContext)
    }

    private var displayedChannelBand: WiFiBand {
        ChannelBandSelectionPolicy.displayedBand(
            manualSelection: selectedChannelBand,
            sidebarSelection: selectedFilterBand,
            syncsWithSidebar: syncsChannelBandWithSidebar
        )
    }

    private var allowsManualChannelBandSelection: Bool {
        ChannelBandSelectionPolicy.allowsManualSelection(
            sidebarSelection: selectedFilterBand,
            syncsWithSidebar: syncsChannelBandWithSidebar
        )
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top) {
                StrongestSignalsPanel(
                    rows: signalModel.strongestSignals(),
                    isScanning: isScanning,
                    privacyModeEnabled: privacyContext.mode == .privacy,
                    appLanguage: appLanguage
                )
                .frame(minWidth: 320, maxWidth: 460)
                ChannelOccupancyPanel(
                    model: channelOccupancyModel,
                    isScanning: isScanning,
                    selectedBand: displayedChannelBand,
                    allowsManualSelection: allowsManualChannelBandSelection,
                    privacyModeEnabled: privacyContext.mode == .privacy,
                    appLanguage: appLanguage
                ) { band in
                    selectedChannelBand = band
                }
                .frame(minWidth: 360, maxWidth: 520)
            }

            VStack(alignment: .leading) {
                StrongestSignalsPanel(
                    rows: signalModel.strongestSignals(),
                    isScanning: isScanning,
                    privacyModeEnabled: privacyContext.mode == .privacy,
                    appLanguage: appLanguage
                )
                ChannelOccupancyPanel(
                    model: channelOccupancyModel,
                    isScanning: isScanning,
                    selectedBand: displayedChannelBand,
                    allowsManualSelection: allowsManualChannelBandSelection,
                    privacyModeEnabled: privacyContext.mode == .privacy,
                    appLanguage: appLanguage
                ) { band in
                    selectedChannelBand = band
                }
            }
        }
    }
}

private struct StrongestSignalsPanel: View {
    let rows: [SignalRowModel]
    let isScanning: Bool
    let privacyModeEnabled: Bool
    let appLanguage: AppLanguage

    var body: some View {
        AnalysisPanel(title: .strongestSignals) {
            if rows.isEmpty {
                EmptyAnalysisState(message: isScanning ? L10n.string(.scanningForNetworks) : L10n.string(.beaconTrace(
                    "noNetworksMatchFilters",
                    defaultValue: "No networks match the current filters."
                )))
            } else {
                Chart(rows) { row in
                    let displayName = L10n.networkDisplayName(
                        row.displayName,
                        isPlaceholder: row.displayNameIsPlaceholder
                    )
                    let accessibilityLabel = privacyModeEnabled
                        ? L10n.privacyNetworkAccessibilityLabel(
                            row.displayName,
                            isPlaceholder: row.displayNameIsPlaceholder
                        )
                        : displayName
                    BarMark(
                        xStart: .value(L10n.string(.beaconTrace("weak", defaultValue: "Weak")), -90),
                        xEnd: .value(L10n.string(.rssi), row.rssi),
                        y: .value(L10n.string(.beaconTrace("network", defaultValue: "Network")), displayName),
                        height: .fixed(12)
                    )
                    .foregroundStyle(row.isConnected ? .green : row.quality.category.chartColor)
                    .accessibilityLabel(accessibilityLabel)
                    .accessibilityValue(L10n.signalAccessibilityValue(rssi: row.rssi, percentage: row.quality.percentage))
                }
                .id(appLanguage)
                .chartXScale(domain: -90 ... -40)
                .chartXAxis {
                    AxisMarks(values: [-90, -80, -70, -60, -50, -40]) {
                        AxisGridLine()
                        AxisTick()
                        AxisValueLabel()
                    }
                }
                .chartXAxisLabel(L10n.string(.beaconTrace("rssiDbm", defaultValue: "RSSI (dBm)")))
                .chartLegend(.hidden)
                .frame(minHeight: 220)
            }
        }
    }

}

private struct ChannelOccupancyPanel: View {
    let model: AnalysisSurfaceModel
    let isScanning: Bool
    let selectedBand: WiFiBand
    let allowsManualSelection: Bool
    let privacyModeEnabled: Bool
    let appLanguage: AppLanguage
    let selectBand: (WiFiBand) -> Void

    private var rows: [ChannelOccupancyModel] {
        model.channelOccupancy(for: selectedBand)
    }

    private var legendRows: [ChannelOccupancyModel] {
        AnalyzerChartOrdering.legendRows(from: rows)
    }

    var body: some View {
        AnalysisPanel(title: .channelFootprint) {
            VStack(alignment: .leading) {
                Text(.channelFootprintNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack {
                    ForEach([WiFiBand.twoPointFourGHz, .fiveGHz, .sixGHz], id: \.self) { band in
                        ChannelBandButton(band: band, isSelected: selectedBand == band) {
                            selectBand(band)
                        }
                        .disabled(!allowsManualSelection)
                    }
                }

                if rows.isEmpty {
                    EmptyAnalysisState(message: isScanning ? L10n.string(.scanningForNetworks) : L10n.noBandNetworks(selectedBand))
                } else {
                    Chart {
                        ForEach(rows) { row in
                            let displayName = L10n.networkDisplayName(
                                row.displayName,
                                isPlaceholder: row.displayNameIsPlaceholder
                            )
                            let accessibilityLabel = privacyModeEnabled
                                ? L10n.privacyNetworkAccessibilityLabel(
                                    row.displayName,
                                    isPlaceholder: row.displayNameIsPlaceholder
                                )
                                : displayName
                            ForEach(row.footprintSegments) { segment in
                                let points = segment.points(peakRSSI: row.visiblePeakRSSI)
                                ForEach(points) { point in
                                    AreaMark(
                                        x: .value(L10n.string(.channel), point.x),
                                        yStart: .value(
                                            L10n.string(.beaconTrace("noiseFloor", defaultValue: "Noise floor")),
                                            ChannelOccupancyModel.noiseFloorRSSI
                                        ),
                                        yEnd: .value(L10n.string(.signal), point.y),
                                        series: .value("Footprint segment", "\(row.id.value)-\(segment.id)")
                                    )
                                    .foregroundStyle(
                                        segment.isPunctured
                                            ? .secondary.opacity(0.08)
                                            : (row.isConnected ? .green.opacity(0.28) : row.quality.category.chartColor.opacity(0.18))
                                    )
                                    .accessibilityLabel(accessibilityLabel)
                                    .accessibilityValue(L10n.channelOccupancyAccessibilityValue(
                                        channel: row.primaryChannel,
                                        widthDescription: L10n.widthDescription(widthMHz: row.widthMHz),
                                        uncertainty: row.uncertainty,
                                        rssi: row.rssi
                                    ))

                                    LineMark(
                                        x: .value(L10n.string(.channel), point.x),
                                        y: .value(L10n.string(.signal), point.y),
                                        series: .value("Footprint segment", "\(row.id.value)-\(segment.id)")
                                    )
                                    .foregroundStyle(segment.isPunctured ? .secondary : (row.isConnected ? .green : row.quality.category.chartColor))
                                    .lineStyle(StrokeStyle(
                                        lineWidth: row.isConnected ? 3 : 2,
                                        lineCap: .round,
                                        lineJoin: .round,
                                        dash: segment.isPunctured ? [3, 3] : []
                                    ))
                                    .accessibilityHidden(true)
                                }
                            }

                            RuleMark(x: .value(
                                L10n.string(.beaconTrace("primaryChannel", defaultValue: "Primary channel")),
                                row.primaryCenterFrequencyMHz.map(Double.init) ?? row.lowerChannel
                            ))
                                .foregroundStyle(row.isConnected ? .green.opacity(0.8) : .secondary.opacity(0.24))
                                .lineStyle(StrokeStyle(lineWidth: row.isConnected ? 1.5 : 1, dash: [3, 3]))
                                .accessibilityHidden(true)

                            PointMark(
                                x: .value(
                                    L10n.string(.beaconTrace("primaryChannel", defaultValue: "Primary channel")),
                                    row.primaryCenterFrequencyMHz.map(Double.init) ?? row.lowerChannel
                                ),
                                y: .value(L10n.string(.rssi), row.visiblePeakRSSI)
                            )
                            .foregroundStyle(row.isConnected ? .green : row.quality.category.chartColor)
                            .symbol(row.isConnected ? .circle : .diamond)
                            .symbolSize(row.isConnected ? 80 : 36)
                            .accessibilityHidden(true)
                        }
                    }
                    .id(channelChartIdentity)
                    .chartXScale(domain: chartDomain)
                    .chartYScale(domain: ChannelOccupancyModel.noiseFloorRSSI ... ChannelOccupancyModel.chartCeilingRSSI)
                    .chartXAxis {
                        AxisMarks(values: axisValues) { value in
                            AxisGridLine()
                            AxisTick()
                            if let frequency = value.as(Double.self) {
                                AxisValueLabel(axisLabel(for: Int(frequency)))
                            }
                        }
                    }
                    .chartXAxisLabel(L10n.string(.beaconTrace("channelFrequencyAxis", defaultValue: "Wi-Fi Channel")))
                    .chartYAxis {
                        AxisMarks(values: [-90, -80, -70, -60, -50, -40]) {
                            AxisGridLine()
                            AxisTick()
                            AxisValueLabel()
                        }
                    }
                    .chartYAxisLabel(L10n.string(.beaconTrace("rssiDbm", defaultValue: "RSSI (dBm)")))
                    .chartLegend(.hidden)
                    .accessibilityHidden(true)
                    .frame(minHeight: 240)

                    ChannelFootprintDetailList(
                        rows: rows,
                        privacyModeEnabled: privacyModeEnabled,
                        appLanguage: appLanguage
                    )
                    ChannelOccupancyLegend(rows: legendRows)
                        .id(appLanguage)
                }
            }
        }
    }

    private var baseDomain: ClosedRange<Double> {
        switch selectedBand {
        case .twoPointFourGHz:
            2400 ... 2490
        case .fiveGHz:
            5160 ... 5850
        case .sixGHz:
            5930 ... 7115
        case .unknown:
            0 ... 1
        }
    }

    private var chartDomain: ClosedRange<Double> {
        guard !rows.isEmpty else {
            return baseDomain
        }

        let lower = min(baseDomain.lowerBound, rows.map(\.lowerChannel).min() ?? baseDomain.lowerBound)
        let upper = max(baseDomain.upperBound, rows.map(\.upperChannel).max() ?? baseDomain.upperBound)
        return lower...upper
    }

    private var channelChartIdentity: String {
        "\(selectedBand.rawValue)-\(appLanguage.rawValue)"
    }

    private var axisValues: [Double] {
        switch selectedBand {
        case .twoPointFourGHz:
            [2412, 2422, 2437, 2452, 2462, 2472]
        case .fiveGHz:
            [5180, 5260, 5500, 5660, 5745, 5825]
        case .sixGHz:
            [5955, 6135, 6295, 6455, 6615, 6775, 6935, 7095]
        case .unknown:
            []
        }
    }

    private func axisLabel(for centerFrequencyMHz: Int) -> String {
        let converter = WiFiChannelFrequencyConverter()
        if let channel = converter.channelNumber(centerFrequencyMHz: centerFrequencyMHz, band: selectedBand) {
            return L10n.channelLabel(channel)
        }
        return "\(L10n.integer(centerFrequencyMHz)) MHz"
    }

}

enum AnalyzerChartOrdering {
    static func legendRows(from rows: [ChannelOccupancyModel], limit: Int = 4) -> [ChannelOccupancyModel] {
        Array(rows.sorted(by: NetworkOrdering.channelLegendPrecedes).prefix(limit))
    }
}

private struct ChannelBandButton: View {
    let band: WiFiBand
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(L10n.bandDisplayName(band), action: action)
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(isSelected ? .accentColor : .secondary)
            .bold(isSelected)
            .background(isSelected ? Color.accentColor.opacity(0.16) : Color.clear, in: .rect(cornerRadius: 5))
            .accessibilityLabel("\(L10n.string(.channelBandAccessibilityPrefix)) \(L10n.bandDisplayName(band))")
            .accessibilityValue(isSelected ? L10n.string(.selected) : L10n.string(.beaconTrace(
                "notSelected",
                defaultValue: "Not selected"
            )))
    }
}

private struct ChannelOccupancyLegend: View {
    let rows: [ChannelOccupancyModel]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                chips
            }

            VStack(alignment: .leading) {
                chips
            }
        }
    }

    private var chips: some View {
        ForEach(rows) { row in
            HStack {
                Circle()
                    .fill(row.isConnected ? .green : row.quality.category.chartColor)
                    .frame(width: 8, height: 8)
                Text(L10n.networkDisplayName(row.displayName, isPlaceholder: row.displayNameIsPlaceholder))
                    .lineLimit(1)
                    .bold(row.isConnected)
                Text(L10n.channelLabel(row.primaryChannel))
                    .foregroundStyle(.secondary)
                Text(L10n.widthDescription(widthMHz: row.widthMHz))
                    .foregroundStyle(.secondary)
                Text(L10n.dbmValue(row.rssi))
                    .foregroundStyle(.secondary)
            }
            .font(.caption)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(.secondary.opacity(0.10), in: .rect(cornerRadius: 4))
        }
    }

}

private struct ChannelFootprintDetailList: View {
    let rows: [ChannelOccupancyModel]
    let privacyModeEnabled: Bool
    let appLanguage: AppLanguage

    var body: some View {
        ScrollView {
            VStack(alignment: .leading) {
                ForEach(rows) { row in
                    ChannelFootprintDetailChip(
                        text: L10n.channelOccupancyAccessibilityRow(
                            displayName: row.displayName,
                            displayNameIsPlaceholder: row.displayNameIsPlaceholder,
                            privacyModeEnabled: privacyModeEnabled,
                            channel: row.primaryChannel,
                            widthDescription: L10n.widthDescription(widthMHz: row.widthMHz),
                            uncertainty: row.uncertainty,
                            rssi: row.rssi
                        )
                    )
                }
            }
        }
        .id(appLanguage)
        .frame(height: 44)
        .scrollIndicators(.hidden)
    }
}

private struct ChannelFootprintDetailChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption2)
            .lineLimit(2)
            .frame(maxWidth: 220, alignment: .leading)
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(.secondary.opacity(0.08), in: .rect(cornerRadius: 4))
            .focusable()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
    }
}

private extension SignalQualityCategory {
    var chartColor: Color {
        switch self {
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

private struct AnalysisPanel<Content: View>: View {
    let title: LocalizedStringResource
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading) {
            Text(title)
                .font(.headline)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.quaternary, in: .rect(cornerRadius: 8))
        .clipped()
    }
}

private struct EmptyAnalysisState: View {
    let message: String

    var body: some View {
        VStack {
            Image(systemName: "chart.xyaxis.line")
                .font(.largeTitle)
                .foregroundStyle(.secondary)

            Text(message)
                .font(.title2)
                .bold()
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
        }
        .padding()
        .frame(minHeight: 180)
    }
}
