@testable import BeaconTraceCore
import Testing

@Suite("Channel block calculator")
struct ChannelBlockCalculatorTests {
    private let calculator = ChannelBlockCalculator()

    @Test("Uses 20 MHz as the fallback width")
    func usesFallbackWidth() {
        let block = calculator.block(primary: 6, band: .twoPointFourGHz, widthMHz: nil)

        #expect(block == 2427.0...2447.0)
    }

    @Test("Calculates 80 MHz channel span in MHz")
    func calculatesWideChannelSpan() {
        let block = calculator.block(primary: 36, band: .fiveGHz, widthMHz: 80)

        #expect(block == 5170.0...5250.0)
    }

    @Test("Builds a bounding range across non-contiguous segments")
    func buildsBoundingRangeAcrossNonContiguousSegments() {
        let block = ChannelBlockCalculator.boundingBlock(for: [
            ChannelSegment(centerFrequencyMHz: 5210, widthMHz: 80, role: .occupied, source: .parsedInformationElement),
            ChannelSegment(centerFrequencyMHz: 5775, widthMHz: 80, role: .occupied, source: .parsedInformationElement)
        ])

        #expect(block == 5170.0...5815.0)
    }

    @Test("Rejects invalid primary channels")
    func rejectsInvalidPrimaryChannel() {
        let block = calculator.block(primary: 0, band: .sixGHz, widthMHz: 20)

        #expect(block == nil)
    }
}
