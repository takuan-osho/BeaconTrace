import BeaconTraceCore
import Charts
import SwiftUI

struct AnalyzerChartsView: View {
    let networks: [WiFiNetwork]
    let selectedFilterBand: WiFiBand?
    let syncsChannelBandWithSidebar: Bool
    @State private var selectedChannelBand: WiFiBand = .twoPointFourGHz

    private var model: AnalysisSurfaceModel {
        AnalysisSurfaceModel(networks: networks)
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
                StrongestSignalsPanel(rows: model.strongestSignals())
                ChannelOccupancyPanel(
                    model: model,
                    selectedBand: displayedChannelBand,
                    allowsManualSelection: allowsManualChannelBandSelection
                ) { band in
                    selectedChannelBand = band
                }
            }

            VStack(alignment: .leading) {
                StrongestSignalsPanel(rows: model.strongestSignals())
                ChannelOccupancyPanel(
                    model: model,
                    selectedBand: displayedChannelBand,
                    allowsManualSelection: allowsManualChannelBandSelection
                ) { band in
                    selectedChannelBand = band
                }
            }
        }
    }
}

private struct StrongestSignalsPanel: View {
    let rows: [SignalRowModel]

    var body: some View {
        AnalysisPanel(title: "Strongest Signals") {
            if rows.isEmpty {
                EmptyAnalysisState(message: "No networks match the current filters.")
            } else {
                Chart(rows) { row in
                    BarMark(
                        xStart: .value("Weak", -90),
                        xEnd: .value("RSSI", row.rssi),
                        y: .value("Network", row.displayName),
                        height: .fixed(12)
                    )
                    .foregroundStyle(row.isConnected ? .green : row.quality.category.chartColor)
                    .accessibilityLabel(row.displayName)
                    .accessibilityValue("\(row.rssi) dBm, \(row.quality.percentage) percent")
                }
                .chartXScale(domain: -90 ... -40)
                .chartXAxis {
                    AxisMarks(values: [-90, -80, -70, -60, -50, -40]) {
                        AxisGridLine()
                        AxisTick()
                        AxisValueLabel()
                    }
                }
                .chartXAxisLabel("RSSI (dBm)")
                .chartLegend(.hidden)
                .frame(minHeight: 220)
            }
        }
    }

}

private struct ChannelOccupancyPanel: View {
    let model: AnalysisSurfaceModel
    let selectedBand: WiFiBand
    let allowsManualSelection: Bool
    let selectBand: (WiFiBand) -> Void

    private var rows: [ChannelOccupancyModel] {
        model.channelOccupancy(for: selectedBand)
    }

    private var legendRows: [ChannelOccupancyModel] {
        Array(
            rows
                .sorted { first, second in
                    if first.isConnected != second.isConnected {
                        first.isConnected
                    } else {
                        first.rssi > second.rssi
                    }
                }
                .prefix(4)
        )
    }

    var body: some View {
        AnalysisPanel(title: "Channel Occupancy") {
            VStack(alignment: .leading) {
                HStack {
                    ForEach([WiFiBand.twoPointFourGHz, .fiveGHz, .sixGHz], id: \.self) { band in
                        ChannelBandButton(band: band, isSelected: selectedBand == band) {
                            selectBand(band)
                        }
                        .disabled(!allowsManualSelection)
                    }
                }

                if rows.isEmpty {
                    EmptyAnalysisState(message: "No \(selectedBand.rawValue) networks are visible.")
                } else {
                    Chart {
                        ForEach(rows) { row in
                            AreaPlot(
                                x: "Channel",
                                yStart: "Noise floor",
                                yEnd: "Signal",
                                domain: row.channelDomain
                            ) { channel in
                                (
                                    yStart: ChannelOccupancyModel.noiseFloorRSSI,
                                    yEnd: row.estimatedSignal(at: channel)
                                )
                            }
                            .foregroundStyle(row.isConnected ? .green.opacity(0.28) : row.quality.category.chartColor.opacity(0.18))
                            .accessibilityLabel(row.displayName)
                            .accessibilityValue("Channel \(row.primaryChannel), \(row.widthMHz) MHz, \(row.rssi) dBm")

                            LinePlot(
                                x: "Channel",
                                y: "Signal",
                                domain: row.channelDomain
                            ) { channel in
                                row.estimatedSignal(at: channel)
                            }
                            .foregroundStyle(row.isConnected ? .green : row.quality.category.chartColor)
                            .lineStyle(StrokeStyle(lineWidth: row.isConnected ? 3 : 2, lineCap: .round, lineJoin: .round))
                            .accessibilityHidden(true)

                            RuleMark(x: .value("Primary channel", row.primaryChannel))
                                .foregroundStyle(row.isConnected ? .green.opacity(0.8) : .secondary.opacity(0.24))
                                .lineStyle(StrokeStyle(lineWidth: row.isConnected ? 1.5 : 1, dash: [3, 3]))
                                .accessibilityHidden(true)

                            PointMark(
                                x: .value("Primary channel", row.primaryChannel),
                                y: .value("RSSI", row.visiblePeakRSSI)
                            )
                            .foregroundStyle(row.isConnected ? .green : row.quality.category.chartColor)
                            .symbol(row.isConnected ? .circle : .diamond)
                            .symbolSize(row.isConnected ? 80 : 36)
                            .accessibilityHidden(true)
                        }
                    }
                    .id(selectedBand)
                    .chartXScale(domain: chartDomain)
                    .chartYScale(domain: ChannelOccupancyModel.noiseFloorRSSI ... ChannelOccupancyModel.chartCeilingRSSI)
                    .chartXAxis {
                        AxisMarks(values: axisValues) {
                            AxisGridLine()
                            AxisTick()
                            AxisValueLabel()
                        }
                    }
                    .chartXAxisLabel("Estimated occupied channels")
                    .chartYAxis {
                        AxisMarks(values: [-90, -80, -70, -60, -50, -40]) {
                            AxisGridLine()
                            AxisTick()
                            AxisValueLabel()
                        }
                    }
                    .chartYAxisLabel("RSSI (dBm)")
                    .chartLegend(.hidden)
                    .accessibilityHidden(true)
                    .frame(minHeight: 240)

                    ChannelOccupancyAccessibilityList(rows: rows)
                    ChannelOccupancyLegend(rows: legendRows)
                }
            }
        }
    }

    private var baseDomain: ClosedRange<Double> {
        switch selectedBand {
        case .twoPointFourGHz:
            1 ... 14
        case .fiveGHz:
            32 ... 170
        case .sixGHz:
            1 ... 233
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

    private var axisValues: [Double] {
        switch selectedBand {
        case .twoPointFourGHz:
            [1, 3, 6, 9, 11, 13]
        case .fiveGHz:
            [36, 52, 100, 132, 149, 165]
        case .sixGHz:
            [1, 37, 69, 101, 133, 165, 197, 229]
        case .unknown:
            []
        }
    }

}

private struct ChannelBandButton: View {
    let band: WiFiBand
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(band.rawValue, action: action)
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(isSelected ? .accentColor : .secondary)
            .bold(isSelected)
            .background(isSelected ? Color.accentColor.opacity(0.16) : Color.clear, in: .rect(cornerRadius: 5))
            .accessibilityLabel("Channel band \(band.rawValue)")
            .accessibilityValue(isSelected ? "Selected" : "Not selected")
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
                Text(row.displayName)
                    .lineLimit(1)
                    .bold(row.isConnected)
                Text("Ch \(row.primaryChannel)")
                    .foregroundStyle(.secondary)
                Text(row.rssi, format: .number)
                    .foregroundStyle(.secondary)
                    + Text(" dBm")
                    .foregroundStyle(.secondary)
            }
            .font(.caption)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(.secondary.opacity(0.10), in: .rect(cornerRadius: 4))
        }
    }

}

private struct ChannelOccupancyAccessibilityList: View {
    let rows: [ChannelOccupancyModel]

    var body: some View {
        VStack {
            ForEach(rows) { row in
                Text("\(row.displayName), Channel \(row.primaryChannel), \(row.widthMHz) MHz, \(row.rssi) dBm")
            }
        }
        .frame(width: 1, height: 1)
        .opacity(0.01)
        .accessibilityElement(children: .contain)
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
    let title: String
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
