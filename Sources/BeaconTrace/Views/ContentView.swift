import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationSplitView {
            List(selection: .constant("all")) {
                Section("Bands") {
                    Label("All Networks", systemImage: "wifi")
                        .tag("all")
                    Label("2.4 GHz", systemImage: "dot.radiowaves.left.and.right")
                        .tag("2ghz")
                    Label("5 GHz", systemImage: "dot.radiowaves.left.and.right")
                        .tag("5ghz")
                    Label("6 GHz", systemImage: "dot.radiowaves.left.and.right")
                        .tag("6ghz")
                }
            }
            .navigationTitle("BeaconTrace")
        } detail: {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Wi-Fi Analyzer")
                            .font(.title)
                            .bold()
                        Text("Project bootstrap is ready. Scanning services are implemented in the next task phase.")
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button("Scan", systemImage: "arrow.clockwise") {}
                        .buttonStyle(.borderedProminent)
                        .disabled(true)
                }

                Divider()

                ContentUnavailableView(
                    "Scanner Not Connected",
                    systemImage: "wifi.exclamationmark",
                    description: Text("The native macOS app shell is running. CoreWLAN scanning, permission handling, charts, and network table rendering will be added next.")
                )

                Spacer()
            }
            .padding()
        }
    }
}
