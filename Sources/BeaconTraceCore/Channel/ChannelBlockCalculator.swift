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
        guard let segment = result.occupiedSegments.first else { return nil }
        return Double(segment.frequencyRangeMHz.lowerBound)...Double(segment.frequencyRangeMHz.upperBound)
    }

    public func channelInfo(primary: Int, band: WiFiBand, widthMHz: Int?) -> ChannelInfo {
        let result = builder.segments(for: ChannelDerivationInput(
            band: band,
            primaryChannelNumber: primary,
            advertisedWidthMHz: normalizedWidth(widthMHz),
            dataSources: [.coreWLAN]
        ))
        let segment = result.occupiedSegments.first
        return ChannelInfo(
            primary: primary,
            band: band,
            widthMHz: normalizedWidth(widthMHz),
            block: segment.map {
                Double($0.frequencyRangeMHz.lowerBound)...Double($0.frequencyRangeMHz.upperBound)
            },
            segments: result.occupiedSegments,
            uncertainty: result.uncertainty
        )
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
