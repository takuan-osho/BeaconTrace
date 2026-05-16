import Foundation

public struct NetworkObservationID: Hashable, Sendable, CustomStringConvertible {
    public let value: String

    public init(ssid: String?, bssid: BSSID?) {
        if let bssid {
            value = "bssid:\(bssid.value)"
        } else {
            value = "ephemeral:\(ssid ?? "hidden")"
        }
    }

    public init(_ value: String) {
        self.value = value
    }

    public var description: String {
        value
    }
}
