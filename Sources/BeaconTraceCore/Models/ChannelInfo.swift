import Foundation

public struct ChannelInfo: Equatable, Sendable {
    public var primary: Int
    public var band: WiFiBand
    public var widthMHz: Int?
    public var block: ClosedRange<Double>?

    public init(primary: Int, band: WiFiBand, widthMHz: Int? = nil, block: ClosedRange<Double>? = nil) {
        self.primary = primary
        self.band = band
        self.widthMHz = widthMHz
        self.block = block
    }
}
