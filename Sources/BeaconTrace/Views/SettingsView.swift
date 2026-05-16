import SwiftUI

struct SettingsView: View {
    var body: some View {
        Form {
            Text("Auto scan interval is configured in the main window.")
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 420)
    }
}
