import BeaconTraceCore
import Testing

@Suite("Wi-Fi channel frequency converter")
struct WiFiChannelFrequencyConverterTests {
    private let converter = WiFiChannelFrequencyConverter()

    @Test("Converts 2.4 GHz channels to primary center frequencies")
    func convertsTwoPointFourGHzChannels() {
        #expect(converter.primaryCenterFrequencyMHz(channel: 1, band: .twoPointFourGHz) == 2412)
        #expect(converter.primaryCenterFrequencyMHz(channel: 6, band: .twoPointFourGHz) == 2437)
        #expect(converter.primaryCenterFrequencyMHz(channel: 11, band: .twoPointFourGHz) == 2462)
        #expect(converter.primaryCenterFrequencyMHz(channel: 14, band: .twoPointFourGHz) == 2484)
    }

    @Test("Converts 5 GHz channels to primary center frequencies")
    func convertsFiveGHzChannels() {
        #expect(converter.primaryCenterFrequencyMHz(channel: 36, band: .fiveGHz) == 5180)
        #expect(converter.primaryCenterFrequencyMHz(channel: 40, band: .fiveGHz) == 5200)
        #expect(converter.primaryCenterFrequencyMHz(channel: 149, band: .fiveGHz) == 5745)
    }

    @Test("Rejects unsupported 5 GHz channel labels")
    func rejectsUnsupportedFiveGHzChannels() {
        #expect(converter.primaryCenterFrequencyMHz(channel: 1, band: .fiveGHz) == nil)
        #expect(converter.primaryCenterFrequencyMHz(channel: 42, band: .fiveGHz) == nil)
        #expect(converter.primaryCenterFrequencyMHz(channel: 196, band: .fiveGHz) == nil)
    }

    @Test("Converts supported 6 GHz labels and special channel 2")
    func convertsSixGHzChannels() {
        #expect(converter.primaryCenterFrequencyMHz(channel: 1, band: .sixGHz) == 5955)
        #expect(converter.primaryCenterFrequencyMHz(channel: 2, band: .sixGHz) == 5935)
        #expect(converter.primaryCenterFrequencyMHz(channel: 5, band: .sixGHz) == 5975)
        #expect(converter.primaryCenterFrequencyMHz(channel: 3, band: .sixGHz) == nil)
    }

    @Test("Maps center frequencies back to channel labels")
    func mapsCenterFrequenciesBackToChannelLabels() {
        #expect(converter.channelNumber(centerFrequencyMHz: 2412, band: .twoPointFourGHz) == 1)
        #expect(converter.channelNumber(centerFrequencyMHz: 2484, band: .twoPointFourGHz) == 14)
        #expect(converter.channelNumber(centerFrequencyMHz: 5180, band: .fiveGHz) == 36)
        #expect(converter.channelNumber(centerFrequencyMHz: 5935, band: .sixGHz) == 2)
        #expect(converter.channelNumber(centerFrequencyMHz: 5960, band: .sixGHz) == nil)
    }

    @Test("Does not label 5 GHz wide centers as primary channels")
    func doesNotLabelFiveGHzWideCentersAsPrimaryChannels() {
        #expect(converter.channelNumber(centerFrequencyMHz: 5190, band: .fiveGHz) == nil)
        #expect(converter.channelNumber(centerFrequencyMHz: 5210, band: .fiveGHz) == nil)
    }

    @Test("Rejects invalid channels")
    func rejectsInvalidChannels() {
        #expect(converter.primaryCenterFrequencyMHz(channel: 0, band: .twoPointFourGHz) == nil)
        #expect(converter.primaryCenterFrequencyMHz(channel: 200, band: .fiveGHz) == nil)
        #expect(converter.primaryCenterFrequencyMHz(channel: 233, band: .unknown) == nil)
    }
}
