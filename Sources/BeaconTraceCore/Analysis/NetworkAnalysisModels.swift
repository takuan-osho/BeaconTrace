import Foundation

public struct SignalRowModel: Identifiable, Equatable, Sendable {
    public let id: NetworkObservationID
    public let displayName: String
    public let displayNameIsPlaceholder: Bool
    public let bssid: String
    public let rssi: Int
    public let quality: SignalQuality
    public let band: WiFiBand
    public let channel: Int
    public let widthMHz: Int?
    public let security: SecurityKind
    public let isConnected: Bool
    let sortIdentifier: String
    let sortsAsSSIDBacked: Bool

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

    public var securitySortValue: SecurityKind {
        security
    }

    public var connectedSortValue: Int {
        isConnected ? 1 : 0
    }

    public init(network: WiFiNetwork, privacyContext: PrivacyDisplayContext = PrivacyDisplayContext()) {
        let display = privacyContext.displayName(for: network)

        id = network.id
        displayName = display.value
        displayNameIsPlaceholder = display.isPlaceholder
        bssid = privacyContext.bssidDisplayName(for: network)
        rssi = network.rssi
        quality = SignalQuality(rssi: network.rssi)
        band = network.channel.band
        channel = network.channel.primary
        widthMHz = network.channel.widthMHz
        security = network.security.kind
        isConnected = privacyContext.showsConnectedState(for: network)
        sortIdentifier = privacyContext.mode == .privacy ? display.value : network.id.value
        sortsAsSSIDBacked = privacyContext.mode == .privacy ? true : network.ssid != nil
    }
}

public struct ChannelOccupancyModel: Identifiable, Equatable, Sendable {
    public static let noiseFloorRSSI = -95.0
    public static let chartCeilingRSSI = -35.0

    public let id: NetworkObservationID
    public let displayName: String
    public let displayNameIsPlaceholder: Bool
    public let band: WiFiBand
    public let primaryChannel: Int
    public let primaryCenterFrequencyMHz: Int?
    public let widthMHz: Int
    public let channelDomains: [ClosedRange<Double>]
    public let lowerChannel: Double
    public let upperChannel: Double
    public let rssi: Int
    public let quality: SignalQuality
    public let isConnected: Bool
    let sortIdentifier: String

    public init?(network: WiFiNetwork, privacyContext: PrivacyDisplayContext = PrivacyDisplayContext()) {
        let blocks = Self.blocks(from: network.channel)
        guard !blocks.isEmpty else {
            return nil
        }

        let display = privacyContext.displayName(for: network)

        id = network.id
        displayName = display.value
        displayNameIsPlaceholder = display.isPlaceholder
        band = network.channel.band
        primaryChannel = network.channel.primary
        primaryCenterFrequencyMHz = WiFiChannelFrequencyConverter()
            .primaryCenterFrequencyMHz(channel: network.channel.primary, band: network.channel.band)
        widthMHz = network.channel.widthMHz ?? 20
        channelDomains = blocks
        lowerChannel = blocks.map(\.lowerBound).min() ?? 0
        upperChannel = blocks.map(\.upperBound).max() ?? 0
        rssi = network.rssi
        quality = SignalQuality(rssi: network.rssi)
        isConnected = privacyContext.showsConnectedState(for: network)
        sortIdentifier = privacyContext.mode == .privacy ? display.value : network.id.value
    }

    public var channelDomain: ClosedRange<Double> {
        lowerChannel...upperChannel
    }

    public var visiblePeakRSSI: Double {
        min(max(Double(rssi), Self.noiseFloorRSSI), Self.chartCeilingRSSI)
    }

    public func estimatedSignal(at channel: Double) -> Double {
        channelDomains.map { estimatedSignal(at: channel, in: $0) }.max() ?? Self.noiseFloorRSSI
    }

    private func estimatedSignal(at channel: Double, in domain: ClosedRange<Double>) -> Double {
        let center = (domain.lowerBound + domain.upperBound) / 2
        let lowerSpan = max(center - domain.lowerBound, 0.5)
        let upperSpan = max(domain.upperBound - center, 0.5)
        let normalizedDistance = if channel <= center {
            abs(channel - center) / lowerSpan
        } else {
            abs(channel - center) / upperSpan
        }

        guard normalizedDistance <= 1 else {
            return Self.noiseFloorRSSI
        }

        let plateauThreshold = 0.55
        let strength = if normalizedDistance <= plateauThreshold {
            1.0
        } else {
            max(0, 1 - ((normalizedDistance - plateauThreshold) / (1 - plateauThreshold)))
        }
        return Self.noiseFloorRSSI + (visiblePeakRSSI - Self.noiseFloorRSSI) * strength
    }

    private static func blocks(from channel: ChannelInfo) -> [ClosedRange<Double>] {
        let segmentBlocks = channel.segments.map {
            Double($0.frequencyRangeMHz.lowerBound)...Double($0.frequencyRangeMHz.upperBound)
        }
        if !segmentBlocks.isEmpty {
            return segmentBlocks
        }
        return channel.block.map { [$0] } ?? []
    }
}

public struct AnalysisSurfaceModel: Equatable, Sendable {
    public let signalRows: [SignalRowModel]
    public let channelOccupancy: [ChannelOccupancyModel]

    public init(networks: [WiFiNetwork], privacyContext: PrivacyDisplayContext = PrivacyDisplayContext()) {
        signalRows = networks
            .map { SignalRowModel(network: $0, privacyContext: privacyContext) }
            .sorted(by: NetworkOrdering.signalRowPrecedes)

        channelOccupancy = networks.compactMap { ChannelOccupancyModel(network: $0, privacyContext: privacyContext) }
    }

    public func strongestSignals(limit: Int = 8) -> [SignalRowModel] {
        Array(signalRows.prefix(limit))
    }

    public func channelOccupancy(for band: WiFiBand) -> [ChannelOccupancyModel] {
        channelOccupancy
            .filter { $0.band == band }
            .sorted(by: NetworkOrdering.channelOccupancyPrecedes)
    }
}
