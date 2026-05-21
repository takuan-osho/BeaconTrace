import Foundation

public enum ChannelGraphUncertainty: Equatable, Sendable {
    case none
    case unknownWidth
    case unknownBand
    case invalidPrimaryChannel
    case ambiguousWideCenter
    case notExposedByAPI
}

public struct ChannelDerivationInput: Equatable, Sendable {
    public var band: WiFiBand
    public var primaryChannelNumber: Int?
    public var advertisedWidthMHz: Int?
    public var explicitWideCenterFrequencyMHz: Int?
    public var explicitSegments: [ChannelSegment]
    public var dataSources: Set<WiFiDataSource>

    public init(
        band: WiFiBand,
        primaryChannelNumber: Int?,
        advertisedWidthMHz: Int?,
        explicitWideCenterFrequencyMHz: Int? = nil,
        explicitSegments: [ChannelSegment] = [],
        dataSources: Set<WiFiDataSource> = []
    ) {
        self.band = band
        self.primaryChannelNumber = primaryChannelNumber
        self.advertisedWidthMHz = advertisedWidthMHz
        self.explicitWideCenterFrequencyMHz = explicitWideCenterFrequencyMHz
        self.explicitSegments = explicitSegments
        self.dataSources = dataSources
    }
}

public struct ChannelDerivationResult: Equatable, Sendable {
    public var primarySegment: ChannelSegment?
    public var occupiedSegments: [ChannelSegment]
    public var uncertainty: ChannelGraphUncertainty

    public init(
        primarySegment: ChannelSegment?,
        occupiedSegments: [ChannelSegment],
        uncertainty: ChannelGraphUncertainty
    ) {
        self.primarySegment = primarySegment
        self.occupiedSegments = occupiedSegments
        self.uncertainty = uncertainty
    }
}

public struct WiFiChannelSegmentBuilder: Sendable {
    private let converter: WiFiChannelFrequencyConverter

    public init(converter: WiFiChannelFrequencyConverter = WiFiChannelFrequencyConverter()) {
        self.converter = converter
    }

    public func segments(for input: ChannelDerivationInput) -> ChannelDerivationResult {
        guard input.band != .unknown else {
            return ChannelDerivationResult(primarySegment: nil, occupiedSegments: [], uncertainty: .unknownBand)
        }

        guard
            let primary = input.primaryChannelNumber,
            let primaryCenter = converter.primaryCenterFrequencyMHz(channel: primary, band: input.band)
        else {
            return ChannelDerivationResult(primarySegment: nil, occupiedSegments: [], uncertainty: .invalidPrimaryChannel)
        }

        let primarySegment = ChannelSegment(
            centerFrequencyMHz: primaryCenter,
            widthMHz: 20,
            role: .primary,
            source: .standardsDerived
        )

        if Self.isValidExplicitSegmentSet(input.explicitSegments, band: input.band, primaryCenterMHz: primaryCenter) {
            return ChannelDerivationResult(
                primarySegment: primarySegment,
                occupiedSegments: input.explicitSegments,
                uncertainty: .none
            )
        }
        if !input.explicitSegments.isEmpty {
            return ChannelDerivationResult(
                primarySegment: primarySegment,
                occupiedSegments: [primarySegment.asOccupied],
                uncertainty: .ambiguousWideCenter
            )
        }

        guard let width = input.advertisedWidthMHz else {
            return ChannelDerivationResult(
                primarySegment: primarySegment,
                occupiedSegments: [primarySegment.asOccupied],
                uncertainty: .unknownWidth
            )
        }

        if width == 20 {
            return ChannelDerivationResult(
                primarySegment: primarySegment,
                occupiedSegments: [primarySegment.asOccupied],
                uncertainty: .none
            )
        }

        if
            let explicitCenter = input.explicitWideCenterFrequencyMHz,
            Self.isSupportedContinuousWidth(width),
            Self.isValidExplicitCenter(explicitCenter, widthMHz: width, band: input.band, primaryCenterMHz: primaryCenter)
        {
            return ChannelDerivationResult(
                primarySegment: primarySegment,
                occupiedSegments: [
                    ChannelSegment(
                        centerFrequencyMHz: explicitCenter,
                        widthMHz: width,
                        role: .occupied,
                        source: .parsedInformationElement
                    )
                ],
                uncertainty: .none
            )
        }
        if input.explicitWideCenterFrequencyMHz != nil {
            return ChannelDerivationResult(
                primarySegment: primarySegment,
                occupiedSegments: [primarySegment.asOccupied],
                uncertainty: .ambiguousWideCenter
            )
        }

        if let derivedCenter = derivedWideCenterFrequencyMHz(primary: primary, band: input.band, widthMHz: width) {
            return ChannelDerivationResult(
                primarySegment: primarySegment,
                occupiedSegments: [
                    ChannelSegment(
                        centerFrequencyMHz: derivedCenter,
                        widthMHz: width,
                        role: .occupied,
                        source: .standardsDerived
                    )
                ],
                uncertainty: .none
            )
        }

        return ChannelDerivationResult(
            primarySegment: primarySegment,
            occupiedSegments: [primarySegment.asOccupied],
            uncertainty: width == 320 ? .notExposedByAPI : .ambiguousWideCenter
        )
    }

    private func derivedWideCenterFrequencyMHz(primary: Int, band: WiFiBand, widthMHz: Int) -> Int? {
        switch band {
        case .fiveGHz:
            return Self.center(for: primary, in: Self.fiveGHzBlocks[widthMHz] ?? [])
        case .sixGHz:
            return Self.center(for: primary, in: Self.sixGHzBlocks[widthMHz] ?? [])
        case .twoPointFourGHz, .unknown:
            return nil
        }
    }

    private static func center(for primary: Int, in blocks: [ChannelBlock]) -> Int? {
        blocks.first { $0.primaryChannels.contains(primary) }?.centerFrequencyMHz
    }

    private static func isSupportedContinuousWidth(_ width: Int) -> Bool {
        [20, 40, 80, 160, 320].contains(width)
    }

    private static func isValidExplicitCenter(
        _ centerFrequencyMHz: Int,
        widthMHz: Int,
        band: WiFiBand,
        primaryCenterMHz: Int
    ) -> Bool {
        let segment = ChannelSegment(
            centerFrequencyMHz: centerFrequencyMHz,
            widthMHz: widthMHz,
            role: .occupied,
            source: .parsedInformationElement
        )
        return isValidSegment(segment, band: band)
            && segment.frequencyRangeMHz.contains(primaryCenterMHz)
    }

    private static func isValidExplicitSegmentSet(
        _ segments: [ChannelSegment],
        band: WiFiBand,
        primaryCenterMHz: Int
    ) -> Bool {
        guard !segments.isEmpty, segments.allSatisfy({ isValidSegment($0, band: band) }) else {
            return false
        }

        return segments.contains {
            $0.role == .occupied
                && !$0.isPunctured
                && $0.frequencyRangeMHz.contains(primaryCenterMHz)
        }
    }

    private static func isValidSegment(_ segment: ChannelSegment, band: WiFiBand) -> Bool {
        guard
            segment.centerFrequencyMHz > 0,
            segment.widthMHz > 0,
            segment.widthMHz.isMultiple(of: 2),
            let bandRange = validFrequencyRangeMHz(for: band)
        else {
            return false
        }

        let range = segment.frequencyRangeMHz
        return bandRange.contains(range.lowerBound) && bandRange.contains(range.upperBound)
    }

    private static func validFrequencyRangeMHz(for band: WiFiBand) -> ClosedRange<Int>? {
        switch band {
        case .twoPointFourGHz:
            2400...2495
        case .fiveGHz:
            5000...5900
        case .sixGHz:
            5925...7125
        case .unknown:
            nil
        }
    }

    private struct ChannelBlock: Sendable {
        let primaryChannels: Set<Int>
        let centerFrequencyMHz: Int
    }

    private static let fiveGHzBlocks: [Int: [ChannelBlock]] = [
        40: [
            ChannelBlock(primaryChannels: [36, 40], centerFrequencyMHz: 5190),
            ChannelBlock(primaryChannels: [44, 48], centerFrequencyMHz: 5230),
            ChannelBlock(primaryChannels: [149, 153], centerFrequencyMHz: 5755),
            ChannelBlock(primaryChannels: [157, 161], centerFrequencyMHz: 5795)
        ],
        80: [
            ChannelBlock(primaryChannels: [36, 40, 44, 48], centerFrequencyMHz: 5210),
            ChannelBlock(primaryChannels: [52, 56, 60, 64], centerFrequencyMHz: 5290),
            ChannelBlock(primaryChannels: [100, 104, 108, 112], centerFrequencyMHz: 5530),
            ChannelBlock(primaryChannels: [116, 120, 124, 128], centerFrequencyMHz: 5610),
            ChannelBlock(primaryChannels: [132, 136, 140, 144], centerFrequencyMHz: 5690),
            ChannelBlock(primaryChannels: [149, 153, 157, 161], centerFrequencyMHz: 5775)
        ],
        160: [
            ChannelBlock(primaryChannels: [36, 40, 44, 48, 52, 56, 60, 64], centerFrequencyMHz: 5250),
            ChannelBlock(primaryChannels: [100, 104, 108, 112, 116, 120, 124, 128], centerFrequencyMHz: 5570)
        ]
    ]

    private static let sixGHzBlocks: [Int: [ChannelBlock]] = [
        80: [
            ChannelBlock(primaryChannels: [1, 5, 9, 13], centerFrequencyMHz: 5985),
            ChannelBlock(primaryChannels: [97, 101, 105, 109], centerFrequencyMHz: 6465)
        ],
        160: [
            ChannelBlock(primaryChannels: [1, 5, 9, 13, 17, 21, 25, 29], centerFrequencyMHz: 6025),
            ChannelBlock(primaryChannels: [33, 37, 41, 45, 49, 53, 57, 61], centerFrequencyMHz: 6185)
        ]
    ]
}

private extension ChannelSegment {
    var asOccupied: ChannelSegment {
        ChannelSegment(
            centerFrequencyMHz: centerFrequencyMHz,
            widthMHz: widthMHz,
            role: .occupied,
            isPunctured: isPunctured,
            source: source
        )
    }
}
