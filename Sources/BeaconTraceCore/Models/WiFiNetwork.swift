import Foundation

public struct WiFiNetwork: Identifiable, Equatable, Sendable {
    public var id: NetworkObservationID
    public var ssid: String?
    public var bssid: BSSID?
    public var rssi: Int
    public var channel: ChannelInfo
    public var security: SecurityInfo
    public var isConnected: Bool
    public var observedAt: Date

    public init(
        id: NetworkObservationID,
        ssid: String?,
        bssid: BSSID?,
        rssi: Int,
        channel: ChannelInfo,
        security: SecurityInfo,
        isConnected: Bool,
        observedAt: Date
    ) {
        self.id = id
        self.ssid = ssid
        self.bssid = bssid
        self.rssi = rssi
        self.channel = channel
        self.security = security
        self.isConnected = isConnected
        self.observedAt = observedAt
    }
}
