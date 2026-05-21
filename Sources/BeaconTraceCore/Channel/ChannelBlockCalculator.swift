import Foundation

public struct ChannelBlockCalculator: Sendable {
    private let builder: WiFiChannelSegmentBuilder

    public init(builder: WiFiChannelSegmentBuilder = WiFiChannelSegmentBuilder()) {
        self.builder = builder
    }

    public func block(primary: Int, band: WiFiBand, widthMHz: Int?) -> ClosedRange<Double>? {
        let result = builder.segments(for: ChannelDerivationInput(
            band: band,
            primaryChannelNumber: primary,
            advertisedWidthMHz: normalizedWidth(widthMHz),
            dataSources: [.coreWLAN]
        ))
        return Self.boundingBlock(for: result.occupiedSegments)
    }

    public func channelInfo(primary: Int, band: WiFiBand, widthMHz: Int?) -> ChannelInfo {
        let result = builder.segments(for: ChannelDerivationInput(
            band: band,
            primaryChannelNumber: primary,
            advertisedWidthMHz: normalizedWidth(widthMHz),
            dataSources: [.coreWLAN]
        ))
        return ChannelInfo(
            primary: primary,
            band: band,
            widthMHz: normalizedWidth(widthMHz),
            block: Self.boundingBlock(for: result.occupiedSegments),
            segments: result.occupiedSegments,
            uncertainty: result.uncertainty
        )
    }

    static func boundingBlock(for segments: [ChannelSegment]) -> ClosedRange<Double>? {
        let ranges = segments.map(\.frequencyRangeMHz)
        guard
            let lower = ranges.map(\.lowerBound).min(),
            let upper = ranges.map(\.upperBound).max()
        else {
            return nil
        }
        return Double(lower)...Double(upper)
    }

    private func normalizedWidth(_ widthMHz: Int?) -> Int? {
        switch widthMHz {
        case 20, 40, 80, 160, 320:
            widthMHz
        default:
            nil
        }
    }
}
