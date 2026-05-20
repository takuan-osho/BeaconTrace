import Foundation

public enum WiFiDataSource: Hashable, Sendable {
    case coreWLAN
    case coreWLANInformationElements
    case parsedInformationElement
    case standardsDerived
}

public enum ChannelSegmentRole: Hashable, Sendable {
    case primary
    case occupied
}

public struct ChannelSegment: Equatable, Identifiable, Sendable {
    public var centerFrequencyMHz: Int
    public var widthMHz: Int
    public var role: ChannelSegmentRole
    public var isPunctured: Bool
    public var source: WiFiDataSource

    public var id: String {
        "\(role)-\(centerFrequencyMHz)-\(widthMHz)-\(isPunctured)-\(source)"
    }

    public var frequencyRangeMHz: ClosedRange<Int> {
        let halfWidth = widthMHz / 2
        return (centerFrequencyMHz - halfWidth)...(centerFrequencyMHz + halfWidth)
    }

    public init(
        centerFrequencyMHz: Int,
        widthMHz: Int,
        role: ChannelSegmentRole,
        isPunctured: Bool = false,
        source: WiFiDataSource
    ) {
        self.centerFrequencyMHz = centerFrequencyMHz
        self.widthMHz = widthMHz
        self.role = role
        self.isPunctured = isPunctured
        self.source = source
    }
}
