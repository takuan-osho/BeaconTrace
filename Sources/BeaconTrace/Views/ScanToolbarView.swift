import SwiftUI

struct ScanToolbarView: View {
    @Bindable var store: ScanStore
    @Bindable var settingsStore: SettingsStore

    var body: some View {
        HStack {
            Button("Scan", systemImage: "arrow.clockwise") {
                store.scanNow()
            }
            .buttonStyle(.borderedProminent)
            .disabled(store.scanState == .scanning)

            Toggle("Auto Scan", isOn: Binding(
                get: { store.isAutoScanEnabled },
                set: { store.setAutoScanEnabled($0) }
            ))
            .toggleStyle(.switch)

            Stepper(
                "Every \(settingsStore.autoScanIntervalSeconds.formatted(.number.precision(.fractionLength(0))))s",
                value: $settingsStore.autoScanIntervalSeconds,
                in: SettingsStore.autoScanIntervalRange,
                step: 1
            )
            .disabled(store.isAutoScanEnabled)

            Spacer()

            Button("Export CSV", systemImage: "square.and.arrow.down") {
                store.exportCSV()
            }
            .disabled(store.filteredNetworks.isEmpty)
        }
    }
}
