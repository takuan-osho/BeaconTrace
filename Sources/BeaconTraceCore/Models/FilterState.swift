import Foundation

public struct FilterState: Equatable, Sendable {
    public var query: String
    public var selectedBand: WiFiBand?
    public var selectedSecurity: String?

    public init(query: String = "", selectedBand: WiFiBand? = nil, selectedSecurity: String? = nil) {
        self.query = query
        self.selectedBand = selectedBand
        self.selectedSecurity = selectedSecurity
    }

    public func matches(_ network: WiFiNetwork) -> Bool {
        if let selectedBand, network.channel.band != selectedBand {
            return false
        }

        return matchesIgnoringBand(network)
    }

    public func matchesIgnoringBand(_ network: WiFiNetwork) -> Bool {
        if let selectedSecurity, network.security.displayName != selectedSecurity {
            return false
        }

        guard !query.isEmpty else {
            return true
        }

        return network.ssid?.localizedStandardContains(query) == true
            || network.bssid?.value.localizedStandardContains(query) == true
    }

    public func matchesIgnoringIdentifierQuery(_ network: WiFiNetwork) -> Bool {
        if let selectedBand, network.channel.band != selectedBand {
            return false
        }

        return matchesIgnoringBandAndIdentifierQuery(network)
    }

    public func matchesIgnoringBandAndIdentifierQuery(_ network: WiFiNetwork) -> Bool {
        if let selectedSecurity, network.security.displayName != selectedSecurity {
            return false
        }

        return true
    }
}
