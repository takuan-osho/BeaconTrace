import Foundation

public struct ChannelBlockCalculator: Sendable {
    public init() {}

    public func block(primary: Int, band: WiFiBand, widthMHz: Int?) -> ClosedRange<Double>? {
        guard primary > 0 else {
            return nil
        }

        let width = normalizedWidth(widthMHz)
        let center = centerChannel(for: primary, band: band)
        let channelSpan = Double(width) / 5.0
        let halfSpan = channelSpan / 2.0
        return (center - halfSpan)...(center + halfSpan)
    }

    public func channelInfo(primary: Int, band: WiFiBand, widthMHz: Int?) -> ChannelInfo {
        ChannelInfo(
            primary: primary,
            band: band,
            widthMHz: normalizedWidth(widthMHz),
            block: block(primary: primary, band: band, widthMHz: widthMHz)
        )
    }

    private func normalizedWidth(_ widthMHz: Int?) -> Int {
        switch widthMHz {
        case 40, 80, 160:
            widthMHz ?? 20
        default:
            20
        }
    }

    private func centerChannel(for primary: Int, band: WiFiBand) -> Double {
        switch band {
        case .twoPointFourGHz, .fiveGHz, .sixGHz, .unknown:
            Double(primary)
        }
    }
}
