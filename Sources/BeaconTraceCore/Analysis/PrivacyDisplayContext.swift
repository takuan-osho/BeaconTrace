import Foundation

public struct PrivacyDisplayContext: Equatable, Sendable {
    public static let hiddenNetworkName = "(hidden)"
    public static let unavailableBSSID = "(unavailable)"

    public let mode: PrivacyDisplayMode

    private let aliasesByID: [NetworkObservationID: String]
    private let protectedBSSIDLabel: String

    public init(
        mode: PrivacyDisplayMode = .standard,
        networks: [WiFiNetwork] = [],
        protectedBSSIDLabel: String = "Protected",
        aliasLabel: @Sendable (Int) -> String = PrivacyDisplayContext.defaultAliasLabel(for:)
    ) {
        self.mode = mode
        self.protectedBSSIDLabel = protectedBSSIDLabel

        guard mode == .privacy else {
            aliasesByID = [:]
            return
        }

        var nextAliasIndex = 1
        var aliases = [NetworkObservationID: String]()

        let aliasOrderedNetworks = networks.enumerated()
            .sorted { first, second in
                if NetworkOrdering.privacyAliasPrecedes(first.element, second.element) {
                    return true
                }

                if NetworkOrdering.privacyAliasPrecedes(second.element, first.element) {
                    return false
                }

                return first.offset < second.offset
            }
            .map(\.element)

        for network in aliasOrderedNetworks {
            guard aliases[network.id] == nil else {
                continue
            }

            aliases[network.id] = aliasLabel(nextAliasIndex)
            nextAliasIndex += 1
        }

        aliasesByID = aliases
    }

    public func displayName(for network: WiFiNetwork) -> PrivacyDisplayName {
        switch mode {
        case .standard:
            let name = network.ssid ?? network.bssid?.value ?? Self.hiddenNetworkName
            return PrivacyDisplayName(value: name, isPlaceholder: network.ssid == nil && network.bssid == nil)
        case .privacy:
            return PrivacyDisplayName(value: alias(for: network), isPlaceholder: false)
        }
    }

    public func bssidDisplayName(for network: WiFiNetwork) -> String {
        switch mode {
        case .standard:
            network.bssid?.value ?? Self.unavailableBSSID
        case .privacy:
            protectedBSSIDLabel
        }
    }

    public func showsConnectedState(for network: WiFiNetwork) -> Bool {
        switch mode {
        case .standard:
            network.isConnected
        case .privacy:
            false
        }
    }

    private func alias(for network: WiFiNetwork) -> String {
        aliasesByID[network.id] ?? Self.defaultAliasLabel(for: 1)
    }

    public static func defaultAliasLabel(for index: Int) -> String {
        index < 10 ? "Network 0\(index)" : "Network \(index)"
    }
}

public enum PrivacyDisplayMode: Equatable, Sendable {
    case standard
    case privacy
}

public struct PrivacyDisplayName: Equatable, Sendable {
    public let value: String
    public let isPlaceholder: Bool

    public init(value: String, isPlaceholder: Bool) {
        self.value = value
        self.isPlaceholder = isPlaceholder
    }
}
