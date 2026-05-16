import Foundation

public struct SignalRowModel: Identifiable, Equatable, Sendable {
    public let id: NetworkObservationID
    public let displayName: String
    public let bssid: String
    public let rssi: Int
    public let quality: SignalQuality
    public let band: WiFiBand
    public let channel: Int
    public let widthMHz: Int?
    public let security: String
    public let isConnected: Bool

    public var signalPercentage: Int {
        quality.percentage
    }

    public var bandName: String {
        band.rawValue
    }

    public var widthDescription: String {
        widthMHz.map { "\($0) MHz" } ?? "Unknown"
    }

    public var widthSortValue: Int {
        widthMHz ?? 0
    }

    public var connectedSortValue: Int {
        isConnected ? 1 : 0
    }

    public init(network: WiFiNetwork) {
        id = network.id
        displayName = network.ssid ?? network.bssid?.value ?? "(hidden)"
        bssid = network.bssid?.value ?? "(unavailable)"
        rssi = network.rssi
        quality = SignalQuality(rssi: network.rssi)
        band = network.channel.band
        channel = network.channel.primary
        widthMHz = network.channel.widthMHz
        security = network.security.displayName
        isConnected = network.isConnected
    }
}

public struct ChannelOccupancyModel: Identifiable, Equatable, Sendable {
    public let id: NetworkObservationID
    public let displayName: String
    public let band: WiFiBand
    public let primaryChannel: Int
    public let widthMHz: Int
    public let lowerChannel: Double
    public let upperChannel: Double
    public let rssi: Int
    public let quality: SignalQuality
    public let isConnected: Bool

    public init?(network: WiFiNetwork) {
        guard let block = network.channel.block else {
            return nil
        }

        id = network.id
        displayName = network.ssid ?? network.bssid?.value ?? "(hidden)"
        band = network.channel.band
        primaryChannel = network.channel.primary
        widthMHz = network.channel.widthMHz ?? 20
        lowerChannel = block.lowerBound
        upperChannel = block.upperBound
        rssi = network.rssi
        quality = SignalQuality(rssi: network.rssi)
        isConnected = network.isConnected
    }
}

public struct AnalysisSurfaceModel: Equatable, Sendable {
    public let signalRows: [SignalRowModel]
    public let channelOccupancy: [ChannelOccupancyModel]

    public init(networks: [WiFiNetwork]) {
        signalRows = networks
            .map(SignalRowModel.init(network:))
            .sorted { first, second in
                if first.rssi == second.rssi {
                    first.displayName.localizedStandardCompare(second.displayName) == .orderedAscending
                } else {
                    first.rssi > second.rssi
                }
            }

        channelOccupancy = networks.compactMap(ChannelOccupancyModel.init(network:))
    }

    public func strongestSignals(limit: Int = 8) -> [SignalRowModel] {
        Array(signalRows.prefix(limit))
    }

    public func channelOccupancy(for band: WiFiBand) -> [ChannelOccupancyModel] {
        channelOccupancy
            .filter { $0.band == band }
            .sorted { first, second in
                if first.primaryChannel == second.primaryChannel {
                    first.rssi > second.rssi
                } else {
                    first.primaryChannel < second.primaryChannel
                }
            }
    }
}
