import BeaconTraceCore
import Charts
import SwiftUI

struct AnalyzerChartsView: View {
    let networks: [WiFiNetwork]
    @State private var selectedChannelBand: WiFiBand = .twoPointFourGHz

    private var model: AnalysisSurfaceModel {
        AnalysisSurfaceModel(networks: networks)
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top) {
                StrongestSignalsPanel(rows: model.strongestSignals())
                ChannelOccupancyPanel(
                    model: model,
                    selectedBand: $selectedChannelBand
                )
            }

            VStack(alignment: .leading) {
                StrongestSignalsPanel(rows: model.strongestSignals())
                ChannelOccupancyPanel(
                    model: model,
                    selectedBand: $selectedChannelBand
                )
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
                    .foregroundStyle(row.isConnected ? .green : color(for: row.quality.category))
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

    private func color(for category: SignalQualityCategory) -> Color {
        switch category {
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

private struct ChannelOccupancyPanel: View {
    let model: AnalysisSurfaceModel
    @Binding var selectedBand: WiFiBand

    private var rows: [ChannelOccupancyModel] {
        model.channelOccupancy(for: selectedBand)
    }

    var body: some View {
        AnalysisPanel(title: "Channel Occupancy") {
            VStack(alignment: .leading) {
                Picker("Channel band", selection: $selectedBand) {
                    Text("2.4 GHz").tag(WiFiBand.twoPointFourGHz)
                    Text("5 GHz").tag(WiFiBand.fiveGHz)
                    Text("6 GHz").tag(WiFiBand.sixGHz)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 280)

                if rows.isEmpty {
                    EmptyAnalysisState(message: "No \(selectedBand.rawValue) networks are visible.")
                } else {
                    Chart(rows) { row in
                        BarMark(
                            xStart: .value("Lower channel", row.lowerChannel),
                            xEnd: .value("Upper channel", row.upperChannel),
                            y: .value("Network", row.displayName),
                            height: .fixed(row.isConnected ? 16 : 10)
                        )
                        .foregroundStyle(row.isConnected ? .green : color(for: row.quality.category))
                        .opacity(row.isConnected ? 1.0 : 0.72)
                        .accessibilityLabel(row.displayName)
                        .accessibilityValue("Channel \(row.primaryChannel), \(row.widthMHz) MHz, \(row.rssi) dBm")
                    }
                    .chartXScale(domain: domain)
                    .chartXAxis {
                        AxisMarks(values: axisValues) {
                            AxisGridLine()
                            AxisTick()
                            AxisValueLabel()
                        }
                    }
                    .chartXAxisLabel("Estimated occupied channels")
                    .chartLegend(.hidden)
                    .frame(minHeight: 240)
                }
            }
        }
    }

    private var domain: ClosedRange<Double> {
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

    private func color(for category: SignalQualityCategory) -> Color {
        switch category {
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
        ContentUnavailableView {
            Label(message, systemImage: "chart.xyaxis.line")
        }
        .frame(minHeight: 180)
    }
}
