import Foundation

public struct ChannelInfo: Equatable, Sendable {
    public var primary: Int
    public var band: WiFiBand
    public var widthMHz: Int?
    public var block: ClosedRange<Double>?
    public var segments: [ChannelSegment]

    public init(
        primary: Int,
        band: WiFiBand,
        widthMHz: Int? = nil,
        block: ClosedRange<Double>? = nil,
        segments: [ChannelSegment] = []
    ) {
        self.primary = primary
        self.band = band
        self.widthMHz = widthMHz
        self.block = block
        self.segments = segments
    }
}
