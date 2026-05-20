import Foundation

public struct WiFiChannelFrequencyConverter: Sendable {
    public init() {}

    public func primaryCenterFrequencyMHz(channel: Int, band: WiFiBand) -> Int? {
        guard channel > 0 else {
            return nil
        }

        switch band {
        case .twoPointFourGHz:
            if (1...13).contains(channel) {
                return 2407 + 5 * channel
            }
            return channel == 14 ? 2484 : nil
        case .fiveGHz:
            guard (1...196).contains(channel) else {
                return nil
            }
            return 5000 + 5 * channel
        case .sixGHz:
            if channel == 2 {
                return 5935
            }
            guard channel <= 233, channel % 4 == 1 else {
                return nil
            }
            return 5950 + 5 * channel
        case .unknown:
            return nil
        }
    }
}
