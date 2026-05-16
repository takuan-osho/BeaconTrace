import BeaconTraceCore
import Foundation
import Testing

@Suite("Information Element parser")
struct InformationElementParserTests {
    private let parser = InformationElementParser()

    @Test("Classifies empty information elements as open")
    func classifiesOpenNetwork() {
        let security = parser.parse(nil)

        #expect(security.displayName == "Open")
        #expect(!security.hasWPAInformationElement)
        #expect(!security.hasRSNInformationElement)
    }

    @Test("Classifies WPA vendor information element")
    func classifiesWPA() {
        let data = Data([221, 4, 0x00, 0x50, 0xf2, 0x01])

        let security = parser.parse(data)

        #expect(security.displayName == "WPA-Personal")
        #expect(security.hasWPAInformationElement)
    }

    @Test("Classifies WPA2 personal RSN")
    func classifiesWPA2Personal() {
        let data = rsnElement(akmTypes: [2])

        let security = parser.parse(data)

        #expect(security.displayName == "WPA2-Personal")
        #expect(security.hasRSNInformationElement)
        #expect(security.akmSuites == [.psk])
        #expect(security.pairwiseCiphers == [.ccmp])
    }

    @Test("Classifies WPA3 transition mode")
    func classifiesWPA3Transition() {
        let data = rsnElement(akmTypes: [2, 8])

        let security = parser.parse(data)

        #expect(security.displayName == "WPA2/WPA3-Personal")
        #expect(security.akmSuites == [.psk, .sae])
    }

    @Test("Marks malformed RSN as unknown")
    func marksMalformedRSNUnknown() {
        let data = Data([48, 3, 0x01, 0x00, 0x00])

        let security = parser.parse(data)

        #expect(security.displayName == "Unknown")
    }

    private func rsnElement(akmTypes: [UInt8]) -> Data {
        var body: [UInt8] = [
            0x01, 0x00,
            0x00, 0x0f, 0xac, 0x04,
            0x01, 0x00,
            0x00, 0x0f, 0xac, 0x04
        ]

        body.append(UInt8(akmTypes.count))
        body.append(0x00)

        for akmType in akmTypes {
            body.append(contentsOf: [0x00, 0x0f, 0xac, akmType])
        }

        return Data([48, UInt8(body.count)] + body)
    }
}
