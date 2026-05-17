import SwiftUI

struct SettingsView: View {
    @Bindable var settingsStore: SettingsStore

    var body: some View {
        TabView {
            Tab("General", systemImage: "gearshape") {
                Form {
                    Section("Scanning") {
                        Toggle(isOn: $settingsStore.defaultAutoScanEnabled) {
                            Text("Enable Auto Scan at launch")
                        }

                        Stepper(
                            "Scan every \(settingsStore.autoScanIntervalSeconds.formatted(.number.precision(.fractionLength(0)))) seconds",
                            value: $settingsStore.autoScanIntervalSeconds,
                            in: SettingsStore.autoScanIntervalRange,
                            step: 1
                        )
                    }

                    Section("Language") {
                        Text("BeaconTrace follows the language selected in macOS System Settings.")
                            .foregroundStyle(.secondary)
                    }
                }
                .formStyle(.grouped)
            }

            Tab("Analysis", systemImage: "chart.xyaxis.line") {
                Form {
                    Section("Channel Occupancy") {
                        Toggle(isOn: $settingsStore.syncChannelOccupancyBandWithSidebar) {
                            Text("Match chart band to sidebar Band filter")
                        }

                        Text("When the sidebar is set to All, the chart keeps its manual band selection.")
                            .foregroundStyle(.secondary)
                    }
                }
                .formStyle(.grouped)
            }
        }
        .scenePadding()
        .frame(width: 480, height: 280)
    }
}
