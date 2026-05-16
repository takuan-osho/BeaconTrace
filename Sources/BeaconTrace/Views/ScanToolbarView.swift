import SwiftUI

struct ScanToolbarView: View {
    @Bindable var store: ScanStore

    var body: some View {
        HStack {
            Button("Scan", systemImage: "arrow.clockwise") {
                store.scanNow()
            }
            .buttonStyle(.borderedProminent)
            .disabled(store.scanState == .scanning)

            Toggle("Auto Scan", isOn: Binding(
                get: { store.isAutoScanEnabled },
                set: { _ in store.toggleAutoScan() }
            ))
            .toggleStyle(.switch)

            Stepper(
                "Every \(store.autoScanIntervalSeconds.formatted(.number.precision(.fractionLength(0))))s",
                value: $store.autoScanIntervalSeconds,
                in: 3...10,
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
