import BeaconTraceCore
import Testing

@Suite("Wi-Fi channel segment builder")
struct WiFiChannelSegmentBuilderTests {
    private let builder = WiFiChannelSegmentBuilder()

    @Test("Builds 2.4 GHz 20 MHz primary ranges")
    func buildsTwoPointFourGHzPrimaryRanges() {
        let result = builder.segments(for: input(band: .twoPointFourGHz, primary: 1, width: 20))

        #expect(result.occupiedSegments.map(\.frequencyRangeMHz) == [2402...2422])
        #expect(result.primarySegment?.centerFrequencyMHz == 2412)
        #expect(result.uncertainty == .none)
    }

    @Test("Keeps adjacent 2.4 GHz channels overlapping in MHz")
    func keepsTwoPointFourGHzOverlap() {
        let channel1 = builder.segments(for: input(band: .twoPointFourGHz, primary: 1, width: 20))
        let channel2 = builder.segments(for: input(band: .twoPointFourGHz, primary: 2, width: 20))

        #expect(channel1.occupiedSegments[0].frequencyRangeMHz.overlaps(channel2.occupiedSegments[0].frequencyRangeMHz))
    }

    @Test("Derives 5 GHz 80 MHz wide center from primary channel 36")
    func derivesFiveGHzWideCenter() {
        let result = builder.segments(for: input(band: .fiveGHz, primary: 36, width: 80))

        #expect(result.primarySegment?.centerFrequencyMHz == 5180)
        #expect(result.occupiedSegments.map(\.centerFrequencyMHz) == [5210])
        #expect(result.occupiedSegments.map(\.frequencyRangeMHz) == [5170...5250])
        #expect(result.uncertainty == .none)
    }

    @Test("Builds 5 GHz primary channel 36 width variants")
    func buildsFiveGHzChannelThirtySixWidthVariants() {
        let twentyMHz = builder.segments(for: input(band: .fiveGHz, primary: 36, width: 20))
        let fortyMHz = builder.segments(for: input(band: .fiveGHz, primary: 36, width: 40))
        let eightyMHz = builder.segments(for: input(band: .fiveGHz, primary: 36, width: 80))

        #expect(twentyMHz.occupiedSegments.map(\.frequencyRangeMHz) == [5170...5190])
        #expect(fortyMHz.occupiedSegments.map(\.frequencyRangeMHz) == [5170...5210])
        #expect(eightyMHz.occupiedSegments.map(\.frequencyRangeMHz) == [5170...5250])
    }

    @Test("Does not confuse primary center with 80 MHz block center")
    func doesNotCenterWideShapeOnPrimaryCenter() {
        let result = builder.segments(for: input(band: .fiveGHz, primary: 40, width: 80))

        #expect(result.primarySegment?.centerFrequencyMHz == 5200)
        #expect(result.occupiedSegments.map(\.centerFrequencyMHz) == [5210])
        #expect(result.occupiedSegments.map(\.frequencyRangeMHz) == [5170...5250])
    }

    @Test("Preserves explicit 80+80 MHz segments")
    func preservesExplicitSegments() {
        let explicit = [
            ChannelSegment(centerFrequencyMHz: 5210, widthMHz: 80, role: .occupied, source: .parsedInformationElement),
            ChannelSegment(centerFrequencyMHz: 5775, widthMHz: 80, role: .occupied, source: .parsedInformationElement)
        ]

        let result = builder.segments(for: input(band: .fiveGHz, primary: 36, width: 160, explicitSegments: explicit))

        #expect(result.occupiedSegments == explicit)
        #expect(result.occupiedSegments.map(\.frequencyRangeMHz) == [5170...5250, 5735...5815])
    }

    @Test("Preserves punctured subsegment state")
    func preservesPuncturedSegments() {
        let explicit = [
            ChannelSegment(centerFrequencyMHz: 5180, widthMHz: 20, role: .occupied, source: .parsedInformationElement),
            ChannelSegment(centerFrequencyMHz: 5200, widthMHz: 20, role: .occupied, isPunctured: true, source: .parsedInformationElement),
            ChannelSegment(centerFrequencyMHz: 5220, widthMHz: 20, role: .occupied, source: .parsedInformationElement),
            ChannelSegment(centerFrequencyMHz: 5240, widthMHz: 20, role: .occupied, source: .parsedInformationElement)
        ]

        let result = builder.segments(for: input(band: .fiveGHz, primary: 36, width: 80, explicitSegments: explicit))

        #expect(result.occupiedSegments.map(\.isPunctured) == [false, true, false, false])
    }

    @Test("Rejects invalid explicit wide center")
    func rejectsInvalidExplicitWideCenter() {
        let result = builder.segments(for: ChannelDerivationInput(
            band: .fiveGHz,
            primaryChannelNumber: 36,
            advertisedWidthMHz: 80,
            explicitWideCenterFrequencyMHz: 6100,
            dataSources: [.parsedInformationElement]
        ))

        #expect(result.occupiedSegments.map(\.frequencyRangeMHz) == [5170...5190])
        #expect(result.uncertainty == .ambiguousWideCenter)
    }

    @Test("Rejects incomplete explicit segment sets")
    func rejectsIncompleteExplicitSegmentSets() {
        let explicit = [
            ChannelSegment(centerFrequencyMHz: 5210, widthMHz: 80, role: .occupied, source: .parsedInformationElement),
            ChannelSegment(centerFrequencyMHz: -1, widthMHz: 80, role: .occupied, source: .parsedInformationElement)
        ]

        let result = builder.segments(for: input(band: .fiveGHz, primary: 36, width: 160, explicitSegments: explicit))

        #expect(result.occupiedSegments.map(\.frequencyRangeMHz) == [5170...5190])
        #expect(result.uncertainty == .ambiguousWideCenter)
    }

    @Test("Rejects explicit segment sets that omit the primary channel")
    func rejectsExplicitSegmentSetsThatOmitPrimaryChannel() {
        let explicit = [
            ChannelSegment(centerFrequencyMHz: 5290, widthMHz: 80, role: .occupied, source: .parsedInformationElement),
            ChannelSegment(centerFrequencyMHz: 5775, widthMHz: 80, role: .occupied, source: .parsedInformationElement)
        ]

        let result = builder.segments(for: input(band: .fiveGHz, primary: 36, width: 160, explicitSegments: explicit))

        #expect(result.occupiedSegments.map(\.frequencyRangeMHz) == [5170...5190])
        #expect(result.uncertainty == .ambiguousWideCenter)
    }

    @Test("Rejects explicit segment sets with odd widths")
    func rejectsExplicitSegmentSetsWithOddWidths() {
        let explicit = [
            ChannelSegment(centerFrequencyMHz: 5180, widthMHz: 21, role: .occupied, source: .parsedInformationElement)
        ]

        let result = builder.segments(for: input(band: .fiveGHz, primary: 36, width: 20, explicitSegments: explicit))

        #expect(result.occupiedSegments.map(\.frequencyRangeMHz) == [5170...5190])
        #expect(result.uncertainty == .ambiguousWideCenter)
    }

    @Test("Falls back to primary-only when width is unknown")
    func unknownWidthUsesPrimaryOnly() {
        let result = builder.segments(for: input(band: .fiveGHz, primary: 36, width: nil))

        #expect(result.occupiedSegments.map(\.frequencyRangeMHz) == [5170...5190])
        #expect(result.uncertainty == .unknownWidth)
    }

    @Test("Avoids unsafe wide derivation")
    func avoidsUnsafeWideDerivation() {
        let twoPointFourGHz = builder.segments(for: input(band: .twoPointFourGHz, primary: 6, width: 40))
        let sixGHz320 = builder.segments(for: input(band: .sixGHz, primary: 33, width: 320))

        #expect(twoPointFourGHz.occupiedSegments.map(\.frequencyRangeMHz) == [2427...2447])
        #expect(twoPointFourGHz.uncertainty == .ambiguousWideCenter)
        #expect(sixGHz320.occupiedSegments.map(\.widthMHz) == [20])
        #expect(sixGHz320.uncertainty == .notExposedByAPI)
    }

    private func input(
        band: WiFiBand,
        primary: Int?,
        width: Int?,
        explicitSegments: [ChannelSegment] = []
    ) -> ChannelDerivationInput {
        ChannelDerivationInput(
            band: band,
            primaryChannelNumber: primary,
            advertisedWidthMHz: width,
            explicitWideCenterFrequencyMHz: nil,
            explicitSegments: explicitSegments,
            dataSources: [.coreWLAN]
        )
    }
}
