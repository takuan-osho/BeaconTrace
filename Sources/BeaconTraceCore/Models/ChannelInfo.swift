import Foundation

public struct ChannelInfo: Equatable, Sendable {
    public var primary: Int
    public var band: WiFiBand
    public var widthMHz: Int?
    public var block: ClosedRange<Double>?
    public var segments: [ChannelSegment]
    public var uncertainty: ChannelGraphUncertainty

    public init(
        primary: Int,
        band: WiFiBand,
        widthMHz: Int? = nil,
        block: ClosedRange<Double>? = nil,
        segments: [ChannelSegment] = [],
        uncertainty: ChannelGraphUncertainty = .none
    ) {
        self.primary = primary
        self.band = band
        self.widthMHz = widthMHz
        self.block = block
        self.segments = segments
        self.uncertainty = uncertainty
    }
}
