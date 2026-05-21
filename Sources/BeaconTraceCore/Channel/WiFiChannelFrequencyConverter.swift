import Foundation

public struct WiFiChannelFrequencyConverter: Sendable {
    private static let validFiveGHzChannels: Set<Int> = [
        32, 36, 40, 44, 48, 52, 56, 60, 64, 68,
        96, 100, 104, 108, 112, 116, 120, 124, 128,
        132, 136, 140, 144, 149, 153, 157, 161, 165,
        169, 173, 177
    ]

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
            guard Self.validFiveGHzChannels.contains(channel) else {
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

    public func channelNumber(centerFrequencyMHz: Int, band: WiFiBand) -> Int? {
        switch band {
        case .twoPointFourGHz:
            if centerFrequencyMHz == 2484 {
                return 14
            }
            let delta = centerFrequencyMHz - 2407
            guard delta > 0, delta % 5 == 0 else { return nil }
            let channel = delta / 5
            return (1...13).contains(channel) ? channel : nil
        case .fiveGHz:
            let delta = centerFrequencyMHz - 5000
            guard delta > 0, delta % 5 == 0 else { return nil }
            let channel = delta / 5
            return Self.validFiveGHzChannels.contains(channel) ? channel : nil
        case .sixGHz:
            if centerFrequencyMHz == 5935 {
                return 2
            }
            let delta = centerFrequencyMHz - 5950
            guard delta > 0, delta % 5 == 0 else { return nil }
            let channel = delta / 5
            return channel <= 233 && channel % 4 == 1 ? channel : nil
        case .unknown:
            return nil
        }
    }
}
