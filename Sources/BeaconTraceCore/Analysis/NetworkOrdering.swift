import Foundation

public enum NetworkOrdering {
    public static func bandRank(_ band: WiFiBand) -> Int {
        switch band {
        case .twoPointFourGHz:
            0
        case .fiveGHz:
            1
        case .sixGHz:
            2
        case .unknown:
            3
        }
    }

    public static func displayPrecedes(_ lhs: WiFiNetwork, _ rhs: WiFiNetwork) -> Bool {
        compareDisplay(lhs, rhs) == .orderedAscending
    }

    public static func privacyAliasPrecedes(_ lhs: WiFiNetwork, _ rhs: WiFiNetwork) -> Bool {
        comparePrivacyAlias(lhs, rhs) == .orderedAscending
    }

    public static func duplicateTieBreakPrecedes(_ lhs: WiFiNetwork, _ rhs: WiFiNetwork) -> Bool {
        compareDuplicateTieBreak(lhs, rhs) == .orderedAscending
    }

    public static func signalRowPrecedes(_ lhs: SignalRowModel, _ rhs: SignalRowModel) -> Bool {
        compareSignalRows(lhs, rhs) == .orderedAscending
    }

    public static func channelOccupancyPrecedes(_ lhs: ChannelOccupancyModel, _ rhs: ChannelOccupancyModel) -> Bool {
        compareChannelOccupancy(lhs, rhs) == .orderedAscending
    }

    public static func channelLegendPrecedes(_ lhs: ChannelOccupancyModel, _ rhs: ChannelOccupancyModel) -> Bool {
        if lhs.isConnected != rhs.isConnected {
            return lhs.isConnected
        }

        let rssiOrder = compare(lhs.rssi, rhs.rssi, descending: true)
        if rssiOrder != .orderedSame {
            return rssiOrder == .orderedAscending
        }

        return compareChannelOccupancy(lhs, rhs) == .orderedAscending
    }

    private static func compareDisplay(_ lhs: WiFiNetwork, _ rhs: WiFiNetwork) -> ComparisonResult {
        firstNonSame(
            compare(lhs.rssi, rhs.rssi, descending: true),
            compare(lhs.isConnected, rhs.isConnected, trueFirst: true),
            compare(lhs.ssid != nil, rhs.ssid != nil, trueFirst: true),
            compareIdentifier(lhs.id.value, rhs.id.value),
            compareBand(lhs.channel.band, rhs.channel.band),
            compare(lhs.channel.primary, rhs.channel.primary),
            compareOptionalWidth(lhs.channel.widthMHz, rhs.channel.widthMHz, knownFirst: true, descending: true),
            compareSecurity(lhs.security.kind, rhs.security.kind),
            compareOptionalDouble(lhs.channel.block?.lowerBound, rhs.channel.block?.lowerBound, knownFirst: true),
            compareOptionalDouble(lhs.channel.block?.upperBound, rhs.channel.block?.upperBound, knownFirst: true)
        )
    }

    private static func comparePrivacyAlias(_ lhs: WiFiNetwork, _ rhs: WiFiNetwork) -> ComparisonResult {
        firstNonSame(
            compare(lhs.rssi, rhs.rssi, descending: true),
            compareBand(lhs.channel.band, rhs.channel.band),
            compare(lhs.channel.primary, rhs.channel.primary),
            compareOptionalWidth(lhs.channel.widthMHz, rhs.channel.widthMHz, knownFirst: true, descending: true),
            compareSecurity(lhs.security.kind, rhs.security.kind),
            compareOptionalDouble(lhs.channel.block?.lowerBound, rhs.channel.block?.lowerBound, knownFirst: true),
            compareOptionalDouble(lhs.channel.block?.upperBound, rhs.channel.block?.upperBound, knownFirst: true),
            compare(stableIdentifierDigest(lhs.id.value), stableIdentifierDigest(rhs.id.value))
        )
    }

    private static func compareDuplicateTieBreak(_ lhs: WiFiNetwork, _ rhs: WiFiNetwork) -> ComparisonResult {
        firstNonSame(
            compareBand(lhs.channel.band, rhs.channel.band),
            compare(lhs.channel.primary, rhs.channel.primary),
            compareOptionalWidth(lhs.channel.widthMHz, rhs.channel.widthMHz, knownFirst: true, descending: true),
            compareSecurity(lhs.security.kind, rhs.security.kind)
        )
    }

    private static func compareSignalRows(_ lhs: SignalRowModel, _ rhs: SignalRowModel) -> ComparisonResult {
        firstNonSame(
            compare(lhs.rssi, rhs.rssi, descending: true),
            compare(lhs.isConnected, rhs.isConnected, trueFirst: true),
            compare(lhs.sortsAsSSIDBacked, rhs.sortsAsSSIDBacked, trueFirst: true),
            compareIdentifier(lhs.sortIdentifier, rhs.sortIdentifier),
            compareBand(lhs.band, rhs.band),
            compare(lhs.channel, rhs.channel),
            compareOptionalWidth(lhs.widthMHz, rhs.widthMHz, knownFirst: true, descending: true),
            compareSecurity(lhs.security, rhs.security)
        )
    }

    private static func compareChannelOccupancy(
        _ lhs: ChannelOccupancyModel,
        _ rhs: ChannelOccupancyModel
    ) -> ComparisonResult {
        firstNonSame(
            compare(lhs.primaryChannel, rhs.primaryChannel),
            compare(lhs.rssi, rhs.rssi, descending: true),
            compare(lhs.isConnected, rhs.isConnected, trueFirst: true),
            compare(!lhs.displayNameIsPlaceholder, !rhs.displayNameIsPlaceholder, trueFirst: true),
            compareBand(lhs.band, rhs.band),
            compareOptionalWidth(lhs.widthMHz, rhs.widthMHz, knownFirst: true, descending: true),
            compare(lhs.lowerChannel, rhs.lowerChannel),
            compare(lhs.upperChannel, rhs.upperChannel),
            compareIdentifier(lhs.sortIdentifier, rhs.sortIdentifier)
        )
    }

    static func compareIdentifier(
        _ lhs: String,
        _ rhs: String,
        localizedOrder: ComparisonResult? = nil
    ) -> ComparisonResult {
        let localizedOrder = localizedOrder ?? lhs.localizedStandardCompare(rhs)
        if localizedOrder != .orderedSame {
            return localizedOrder
        }

        return compare(lhs, rhs)
    }

    private static func compareBand(_ lhs: WiFiBand, _ rhs: WiFiBand) -> ComparisonResult {
        compare(bandRank(lhs), bandRank(rhs))
    }

    private static func compareSecurity(_ lhs: SecurityKind, _ rhs: SecurityKind) -> ComparisonResult {
        if lhs == rhs {
            return .orderedSame
        }

        return lhs < rhs ? .orderedAscending : .orderedDescending
    }

    private static func stableIdentifierDigest(_ value: String) -> UInt64 {
        var hash: UInt64 = 0xcbf29ce484222325

        for byte in value.utf8 {
            hash ^= UInt64(byte)
            hash &*= 0x100000001b3
        }

        return hash
    }

    private static func compareOptionalWidth(
        _ lhs: Int?,
        _ rhs: Int?,
        knownFirst: Bool,
        descending: Bool
    ) -> ComparisonResult {
        compareOptional(lhs, rhs, knownFirst: knownFirst) { left, right in
            compare(left, right, descending: descending)
        }
    }

    private static func compareOptionalDouble(
        _ lhs: Double?,
        _ rhs: Double?,
        knownFirst: Bool
    ) -> ComparisonResult {
        compareOptional(lhs, rhs, knownFirst: knownFirst) { left, right in
            compare(left, right)
        }
    }

    private static func compareOptional<T>(
        _ lhs: T?,
        _ rhs: T?,
        knownFirst: Bool,
        compareWrapped: (T, T) -> ComparisonResult
    ) -> ComparisonResult {
        switch (lhs, rhs) {
        case let (left?, right?):
            compareWrapped(left, right)
        case (.some, nil):
            knownFirst ? .orderedAscending : .orderedDescending
        case (nil, .some):
            knownFirst ? .orderedDescending : .orderedAscending
        case (nil, nil):
            .orderedSame
        }
    }

    private static func compare(_ lhs: Bool, _ rhs: Bool, trueFirst: Bool) -> ComparisonResult {
        if lhs == rhs {
            return .orderedSame
        }

        if lhs {
            return trueFirst ? .orderedAscending : .orderedDescending
        }

        return trueFirst ? .orderedDescending : .orderedAscending
    }

    private static func compare<T: Comparable>(
        _ lhs: T,
        _ rhs: T,
        descending: Bool = false
    ) -> ComparisonResult {
        if lhs == rhs {
            return .orderedSame
        }

        if descending {
            return lhs > rhs ? .orderedAscending : .orderedDescending
        }

        return lhs < rhs ? .orderedAscending : .orderedDescending
    }

    private static func firstNonSame(_ results: ComparisonResult...) -> ComparisonResult {
        results.first { $0 != .orderedSame } ?? .orderedSame
    }
}
