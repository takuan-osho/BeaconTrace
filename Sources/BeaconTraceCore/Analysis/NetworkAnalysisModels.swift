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
    public let securityBadge: SecurityBadge
    public let securitySource: SecurityDataSource
    public let securityDetailText: String
    public let securityDetailEvidence: [SecurityDetailEvidence]
    public let securityWarningEvidence: [SecurityWarning]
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
        securityBadge = Self.securityBadge(for: network.security)
        securitySource = network.security.displaySource
        securityDetailText = Self.securityDetailText(for: network.security)
        securityDetailEvidence = network.security.detailEvidence
        securityWarningEvidence = network.security.warnings
        isConnected = privacyContext.showsConnectedState(for: network)
        sortIdentifier = privacyContext.mode == .privacy ? display.value : network.id.value
        sortsAsSSIDBacked = privacyContext.mode == .privacy ? true : network.ssid != nil
    }

    private static func securityBadge(for security: SecurityInfo) -> SecurityBadge {
        if security.pairwiseCiphers.contains(.tkip) {
            return .legacyWeak
        }

        switch security.kind {
        case .open:
            return .insecure
        case .insecureLegacySecurity:
            return .insecure
        case .wpaPersonal, .wpaEnterprise, .wpaWpa2Personal, .wpaWpa2Enterprise:
            return .legacy
        case .wpa2Personal, .wpa2Enterprise:
            return .standard
        case .wpa2Wpa3Personal, .wpa2Wpa3Enterprise, .enhancedOpenTransition:
            return .compatibilityMode
        case .wpa3Personal, .wpa3Enterprise:
            return .strong
        case .wpa3Enterprise192Bit:
            return .highSecurity
        case .owe:
            return .encryptedNotAuthenticated
        case .unsupportedOrUnrecognizedRSN, .unknown, .legacy:
            return .unknown
        }
    }

    private static func securityDetailText(for security: SecurityInfo) -> String {
        let detailLines = security.detailLines
        guard !detailLines.isEmpty else {
            return security.displayName
        }

        return detailLines.joined(separator: "\n")
    }
}

public struct ChannelOccupancyModel: Identifiable, Equatable, Sendable {
    public static let noiseFloorRSSI = -95.0
    public static let chartCeilingRSSI = -35.0
    public static let footprintPlateauFraction = 0.55

    public let id: NetworkObservationID
    public let displayName: String
    public let displayNameIsPlaceholder: Bool
    public let band: WiFiBand
    public let primaryChannel: Int
    public let primaryCenterFrequencyMHz: Int?
    public let widthMHz: Int?
    public let uncertainty: ChannelGraphUncertainty
    public let footprintSegments: [ChannelFootprintSegmentModel]
    public let channelDomains: [ClosedRange<Double>]
    public let lowerChannel: Double
    public let upperChannel: Double
    public let rssi: Int
    public let quality: SignalQuality
    public let isConnected: Bool
    let sortIdentifier: String

    public init?(network: WiFiNetwork, privacyContext: PrivacyDisplayContext = PrivacyDisplayContext()) {
        let segments = Self.footprintSegments(from: network.channel)
        guard !segments.isEmpty else {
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
        widthMHz = network.channel.widthMHz
        uncertainty = network.channel.uncertainty
        footprintSegments = segments
        channelDomains = segments.map(\.domain)
        lowerChannel = segments.map(\.domain.lowerBound).min() ?? 0
        upperChannel = segments.map(\.domain.upperBound).max() ?? 0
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

        let plateauThreshold = Self.footprintPlateauFraction
        let strength = if normalizedDistance <= plateauThreshold {
            1.0
        } else {
            max(0, 1 - ((normalizedDistance - plateauThreshold) / (1 - plateauThreshold)))
        }
        return Self.noiseFloorRSSI + (visiblePeakRSSI - Self.noiseFloorRSSI) * strength
    }

    public var widthDescription: String {
        widthMHz.map { "\($0) MHz" } ?? "Unknown"
    }

    private static func footprintSegments(from channel: ChannelInfo) -> [ChannelFootprintSegmentModel] {
        let segmentModels = channel.segments.map {
            ChannelFootprintSegmentModel(segment: $0)
        }
        if !segmentModels.isEmpty {
            return segmentModels
        }
        return channel.block.map { [ChannelFootprintSegmentModel(domain: $0, isPunctured: false, source: .coreWLAN)] } ?? []
    }
}

public struct ChannelFootprintSegmentModel: Identifiable, Equatable, Sendable {
    public let id: String
    public let domain: ClosedRange<Double>
    public let isPunctured: Bool
    public let source: WiFiDataSource

    public init(segment: ChannelSegment) {
        id = segment.id
        domain = Double(segment.frequencyRangeMHz.lowerBound)...Double(segment.frequencyRangeMHz.upperBound)
        isPunctured = segment.isPunctured
        source = segment.source
    }

    public init(domain: ClosedRange<Double>, isPunctured: Bool, source: WiFiDataSource) {
        id = "\(domain.lowerBound)-\(domain.upperBound)-\(isPunctured)-\(source)"
        self.domain = domain
        self.isPunctured = isPunctured
        self.source = source
    }

    public func points(peakRSSI: Double) -> [ChannelFootprintPoint] {
        let center = (domain.lowerBound + domain.upperBound) / 2
        let halfWidth = max(center - domain.lowerBound, 0.5)
        let plateauHalfWidth = halfWidth * ChannelOccupancyModel.footprintPlateauFraction
        return [
            ChannelFootprintPoint(x: domain.lowerBound, y: ChannelOccupancyModel.noiseFloorRSSI),
            ChannelFootprintPoint(x: center - plateauHalfWidth, y: peakRSSI),
            ChannelFootprintPoint(x: center + plateauHalfWidth, y: peakRSSI),
            ChannelFootprintPoint(x: domain.upperBound, y: ChannelOccupancyModel.noiseFloorRSSI)
        ]
    }
}

public struct ChannelFootprintPoint: Identifiable, Equatable, Sendable {
    public let x: Double
    public let y: Double

    public var id: String {
        "\(x)-\(y)"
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
