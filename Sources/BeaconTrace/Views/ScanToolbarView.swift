import SwiftUI

struct ScanToolbarView: View {
    @Bindable var store: ScanStore
    @Bindable var settingsStore: SettingsStore

    var body: some View {
        HStack {
            Button(L10n.string(.scan), systemImage: "arrow.clockwise") {
                store.scanNow()
            }
            .buttonStyle(.borderedProminent)
            .disabled(store.scanState == .scanning)

            Toggle(L10n.string(.autoScan), isOn: Binding(
                get: { store.isAutoScanEnabled },
                set: { store.setAutoScanEnabled($0) }
            ))
            .toggleStyle(.switch)

            Stepper(
                L10n.toolbarInterval(seconds: formattedInterval),
                value: $settingsStore.autoScanIntervalSeconds,
                in: SettingsStore.autoScanIntervalRange,
                step: 1
            )
            .disabled(store.isAutoScanEnabled)

            Spacer()

            Toggle(isOn: Binding(
                get: { settingsStore.privacyModeEnabled },
                set: { isEnabled in
                    if isEnabled {
                        store.clearIdentifierSearchForPrivacyMode()
                    }
                    settingsStore.privacyModeEnabled = isEnabled
                }
            )) {
                Label(L10n.string(.privacyMode), systemImage: "shield")
            }
            .toggleStyle(.switch)
            .help(L10n.string(.privacyModeDescription))
            .accessibilityValue(settingsStore.privacyModeEnabled ? L10n.string(.selected) : L10n.string(.notSelected))

            Button(L10n.string(.exportCSV), systemImage: "square.and.arrow.down") {
                store.exportCSV()
            }
            .disabled(store.filteredNetworks.isEmpty)
        }
    }

    private var formattedInterval: String {
        settingsStore.autoScanIntervalSeconds.formatted(.number.precision(.fractionLength(0)))
    }
}
