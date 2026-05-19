import SwiftUI

struct SettingsView: View {
    @Bindable var store: ScanStore
    @Bindable var settingsStore: SettingsStore

    var body: some View {
        TabView {
            Tab(L10n.string(.general), systemImage: "gearshape") {
                Form {
                    Section {
                        Toggle(isOn: $settingsStore.defaultAutoScanEnabled) {
                            Text(.defaultAutoScanEnabled)
                        }

                        Text(.defaultAutoScanEnabledDescription)
                            .foregroundStyle(.secondary)

                        Stepper(
                            L10n.settingsInterval(seconds: formattedInterval),
                            value: Binding(
                                get: { settingsStore.autoScanIntervalSeconds },
                                set: { store.setAutoScanIntervalSeconds($0) }
                            ),
                            in: SettingsStore.autoScanIntervalRange,
                            step: 1
                        )
                    } header: {
                        Text(.scanningSettings)
                    }

                    Section {
                        Text(.languageFollowsSystem)
                            .foregroundStyle(.secondary)
                    } header: {
                        Text(.language)
                    }

                    Section {
                        Toggle(isOn: Binding(
                            get: { settingsStore.privacyModeEnabled },
                            set: { store.setPrivacyModeEnabled($0) }
                        )) {
                            Text(.privacyMode)
                        }

                        Text(.privacyModeDescription)
                            .foregroundStyle(.secondary)
                    } header: {
                        Text(.privacy)
                    }
                }
                .formStyle(.grouped)
            }

            Tab(L10n.string(.analysis), systemImage: "chart.xyaxis.line") {
                Form {
                    Section {
                        Toggle(isOn: $settingsStore.syncChannelOccupancyBandWithSidebar) {
                            Text(.matchChartBandToSidebar)
                        }

                        Text(.syncAllPreservesManualBand)
                            .foregroundStyle(.secondary)
                    } header: {
                        Text(.channelOccupancy)
                    }
                }
                .formStyle(.grouped)
            }
        }
        .scenePadding()
        .frame(minWidth: 520, minHeight: 340)
    }

    private var formattedInterval: String {
        settingsStore.autoScanIntervalSeconds.formatted(.number.precision(.fractionLength(0)))
    }
}
