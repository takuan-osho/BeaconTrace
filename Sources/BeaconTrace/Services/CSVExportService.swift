import AppKit
import BeaconTraceCore
import Foundation

@MainActor
struct CSVExportService {
    func export(networks: [WiFiNetwork], redactsSensitiveIdentifiers: Bool) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "BeaconTrace-\(Date().formatted(.iso8601.year().month().day().dateSeparator(.dash))).csv"
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.canCreateDirectories = true

        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }

        do {
            try csv(for: networks, redactsSensitiveIdentifiers: redactsSensitiveIdentifiers)
                .write(to: url, atomically: true, encoding: .utf8)
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    func csv(for networks: [WiFiNetwork], redactsSensitiveIdentifiers: Bool) -> String {
        let header = "SSID,BSSID,RSSI,Band,Channel,Width,Security,Connected,Observed At"
        let rows = networks.map { network in
            [
                redactsSensitiveIdentifiers ? "[redacted]" : network.ssid ?? "(hidden)",
                redactsSensitiveIdentifiers ? "[redacted]" : network.bssid?.value ?? "(unavailable)",
                String(network.rssi),
                network.channel.band.rawValue,
                String(network.channel.primary),
                network.channel.widthMHz.map(String.init) ?? "Unknown",
                network.security.displayName,
                redactsSensitiveIdentifiers ? "[redacted]" : network.isConnected ? "Yes" : "No",
                network.observedAt.formatted(date: .numeric, time: .standard)
            ]
            .map(escape)
            .joined(separator: ",")
        }

        return ([header] + rows).joined(separator: "\n") + "\n"
    }

    private func escape(_ value: String) -> String {
        let escaped = value.replacing("\"", with: "\"\"")
        return "\"\(escaped)\""
    }
}
