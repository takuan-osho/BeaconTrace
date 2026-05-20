import BeaconTraceCore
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

    @Test("Rejects invalid primary channels")
    func rejectsInvalidPrimaryChannel() {
        let block = calculator.block(primary: 0, band: .sixGHz, widthMHz: 20)

        #expect(block == nil)
    }
}
