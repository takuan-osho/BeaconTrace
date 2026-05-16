import SwiftUI

struct SettingsView: View {
    var body: some View {
        Form {
            Text("Scanner settings will appear after the CoreWLAN services are implemented.")
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 420)
    }
}
