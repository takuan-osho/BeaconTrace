import BeaconTraceCore
import Foundation
import Testing

@Suite("Information Element parser")
struct InformationElementParserTests {
    private let parser = InformationElementParser()

    @Test("Classifies empty information elements as open")
    func classifiesOpenNetwork() {
        let security = parser.parse(nil)

        #expect(security.kind == .open)
        #expect(security.displayName == "Open")
        #expect(!security.hasWPAInformationElement)
        #expect(!security.hasRSNInformationElement)
    }

    @Test("Classifies non-security information elements as open")
    func classifiesNonSecurityInformationElementsAsOpen() {
        let data = Data([0, 3, 0x01, 0x02, 0x03])

        let security = parser.parse(data)

        #expect(security.kind == .open)
        #expect(security.displayName == "Open")
        #expect(!security.hasWPAInformationElement)
        #expect(!security.hasRSNInformationElement)
    }

    @Test("Classifies WPA vendor information element")
    func classifiesWPA() {
        let data = Data([221, 4, 0x00, 0x50, 0xf2, 0x01])

        let security = parser.parse(data)

        #expect(security.kind == .wpaPersonal)
        #expect(security.displayName == "WPA-Personal")
        #expect(security.hasWPAInformationElement)
    }

    @Test("Classifies mixed WPA and WPA2 personal")
    func classifiesMixedWPAAndWPA2Personal() {
        let data = Data([221, 4, 0x00, 0x50, 0xf2, 0x01]) + rsnElement(akmTypes: [2])

        let security = parser.parse(data)

        #expect(security.kind == .wpaWpa2Personal)
        #expect(security.displayName == "WPA/WPA2-Personal")
        #expect(security.hasWPAInformationElement)
        #expect(security.hasRSNInformationElement)
    }

    @Test("Classifies WPA2 personal RSN")
    func classifiesWPA2Personal() {
        let data = rsnElement(akmTypes: [2])

        let security = parser.parse(data)

        #expect(security.kind == .wpa2Personal)
        #expect(security.displayName == "WPA2-Personal")
        #expect(security.hasRSNInformationElement)
        #expect(security.akmSuites == [.psk])
        #expect(security.pairwiseCiphers == [.ccmp])
    }

    @Test("Classifies WPA3 transition mode")
    func classifiesWPA3Transition() {
        let data = rsnElement(akmTypes: [2, 8], pmfCapable: true, pmfRequired: false)

        let security = parser.parse(data)

        #expect(security.kind == .wpa2Wpa3Personal)
        #expect(security.displayName == "WPA2/WPA3-Personal")
        #expect(security.akmSuites == [.psk, .sae])
        #expect(security.pmfCapable == true)
        #expect(security.pmfRequired == false)
        #expect(security.isTransitionMode)
    }

    @Test("Preserves WPA vendor evidence without hiding WPA3 transition RSN")
    func preservesWPAVendorEvidenceWithoutHidingWPA3TransitionRSN() {
        let data = wpaVendorElement() + rsnElement(akmTypes: [2, 8], pmfCapable: true, pmfRequired: false)

        let security = parser.parse(data)

        #expect(security.kind == .wpa2Wpa3Personal)
        #expect(security.displayName == "WPA2/WPA3-Personal")
        #expect(security.hasWPAInformationElement)
        #expect(security.hasRSNInformationElement)
        #expect(security.isTransitionMode)
    }

    @Test("Classifies WPA3 personal RSN")
    func classifiesWPA3Personal() {
        let data = rsnElement(akmTypes: [8], pmfCapable: true, pmfRequired: true)

        let security = parser.parse(data)

        #expect(security.kind == .wpa3Personal)
        #expect(security.displayName == "WPA3-Personal")
        #expect(security.pmfRequired == true)
        #expect(security.detailLines.contains("PMF: Required"))
    }

    @Test("Rejects SAE-only RSN without PMF required")
    func rejectsSAEOnlyRSNWithoutPMFRequired() {
        let data = rsnElement(akmTypes: [8], pmfCapable: true, pmfRequired: false)

        let security = parser.parse(data)

        #expect(security.kind == .unsupportedOrUnrecognizedRSN)
        #expect(security.displayName == "Unsupported or unrecognized RSN")
        #expect(security.warnings.contains(.pmfRequiredMissing))
    }

    @Test("Classifies WPA2 enterprise RSN")
    func classifiesWPA2Enterprise() {
        let data = rsnElement(akmTypes: [1])

        let security = parser.parse(data)

        #expect(security.kind == .wpa2Enterprise)
        #expect(security.displayName == "WPA2-Enterprise")
    }

    @Test("Classifies WPA2 WPA3 enterprise transition RSN")
    func classifiesWPA2WPA3EnterpriseTransition() {
        let data = rsnElement(akmTypes: [1, 12], pmfCapable: true, pmfRequired: false)

        let security = parser.parse(data)

        #expect(security.kind == .wpa2Wpa3Enterprise)
        #expect(security.displayName == "WPA2/WPA3-Enterprise")
        #expect(security.isTransitionMode)
    }

    @Test("Classifies OWE RSN")
    func classifiesOWE() {
        let data = rsnElement(akmTypes: [18])

        let security = parser.parse(data)

        #expect(security.kind == .owe)
        #expect(security.displayName == "Enhanced Open")
        #expect(security.detailLines.contains("Authentication: Unauthenticated encryption"))
        #expect(security.detailLines.contains("Password: Not required"))
    }

    @Test("Classifies WPA3 enterprise 192-bit only with complete suite evidence")
    func classifiesWPA3Enterprise192BitWithCompleteSuiteEvidence() {
        let data = rsnElement(
            groupCipherType: 9,
            pairwiseCipherTypes: [9],
            akmTypes: [12],
            pmfCapable: true,
            pmfRequired: true,
            groupManagementCipherType: 12
        )

        let security = parser.parse(data)

        #expect(security.kind == .wpa3Enterprise192Bit)
        #expect(security.displayName == "WPA3-Enterprise 192-bit")
        #expect(security.akmSuites == [.suiteB192])
        #expect(security.pairwiseCiphers == [.gcmp256])
        #expect(security.groupCipher == .gcmp256)
        #expect(security.groupManagementCipher == .bipGmac256)
    }

    @Test("Rejects Suite B type 13 as WPA3 enterprise 192 bit")
    func rejectsSuiteBType13AsWPA3Enterprise192Bit() {
        let data = rsnElement(
            groupCipherType: 9,
            pairwiseCipherTypes: [9],
            akmTypes: [13],
            pmfCapable: true,
            pmfRequired: true,
            groupManagementCipherType: 12
        )

        let security = parser.parse(data)

        #expect(security.kind == .unsupportedOrUnrecognizedRSN)
        #expect(security.rawSuiteSelectors.contains(RawSuiteSelector(oui: [0x00, 0x0f, 0xac], suiteType: 13, role: .akm)))
    }

    @Test("Preserves unknown suite selectors")
    func preservesUnknownSuiteSelectors() {
        let data = rsnElement(
            pairwiseCipherTypes: [9],
            akmTypes: [24, 25, 99],
            pmfCapable: true,
            pmfRequired: true,
            groupManagementCipherType: 12
        )

        let security = parser.parse(data)

        #expect(security.kind == .unsupportedOrUnrecognizedRSN)
        #expect(security.akmSuites == [.saeExtKey, .ftSaeExtKey, .unknown])
        #expect(security.rawSuiteSelectors.contains(RawSuiteSelector(oui: [0x00, 0x0f, 0xac], suiteType: 99, role: .akm)))
        #expect(security.detailLines.contains("Raw selector: 00-0F-AC:99"))
    }

    @Test("Preserves wrong OUI selectors even when suite type is recognized")
    func preservesWrongOUISelectorsEvenWhenSuiteTypeIsRecognized() {
        let data = rsnElement(
            pairwiseCipherSelectors: [[0x12, 0x34, 0x56, 9]],
            akmSelectors: [[0x12, 0x34, 0x56, 8]],
            pmfCapable: true,
            pmfRequired: true
        )

        let security = parser.parse(data)

        #expect(security.kind == .unsupportedOrUnrecognizedRSN)
        #expect(security.akmSuites == [.unknown])
        #expect(security.pairwiseCiphers == [.unknown])
        #expect(security.rawSuiteSelectors.contains(RawSuiteSelector(oui: [0x12, 0x34, 0x56], suiteType: 8, role: .akm)))
        #expect(security.rawSuiteSelectors.contains(RawSuiteSelector(oui: [0x12, 0x34, 0x56], suiteType: 9, role: .pairwiseCipher)))
    }

    @Test("Preserves unknown selector roles")
    func preservesUnknownSelectorRoles() {
        let data = rsnElement(
            groupCipherSelector: [0x12, 0x34, 0x56, 4],
            pairwiseCipherSelectors: [[0x12, 0x34, 0x56, 9]],
            akmSelectors: [[0x00, 0x0f, 0xac, 99]],
            pmfCapable: true,
            pmfRequired: true,
            groupManagementCipherSelector: [0x12, 0x34, 0x56, 12]
        )

        let security = parser.parse(data)

        #expect(security.rawSuiteSelectors.contains(RawSuiteSelector(oui: [0x12, 0x34, 0x56], suiteType: 4, role: .groupCipher)))
        #expect(security.rawSuiteSelectors.contains(RawSuiteSelector(oui: [0x12, 0x34, 0x56], suiteType: 9, role: .pairwiseCipher)))
        #expect(security.rawSuiteSelectors.contains(RawSuiteSelector(oui: [0x00, 0x0f, 0xac], suiteType: 99, role: .akm)))
        #expect(security.rawSuiteSelectors.contains(RawSuiteSelector(oui: [0x12, 0x34, 0x56], suiteType: 12, role: .groupManagementCipher)))
    }

    @Test("Marks malformed RSN as unknown")
    func marksMalformedRSNUnknown() {
        let data = Data([48, 3, 0x01, 0x00, 0x00])

        let security = parser.parse(data)

        #expect(security.kind == .unknown)
        #expect(security.displayName == "Unknown")
        #expect(security.warnings.contains(.malformedInformationElement))
    }

    @Test("Falls back to CoreWLAN when parsed information elements are malformed")
    func fallsBackToCoreWLANWhenParsedInformationElementsAreMalformed() {
        let data = Data([48, 3, 0x01, 0x00, 0x00])

        let security = parser.parse(data, coreWLANClassifications: [.wpa2Personal])

        #expect(security.kind == .wpa2Personal)
        #expect(security.sourcePriority == [.coreWLANInformationElements, .coreWLAN])
        #expect(security.warnings.contains(.malformedInformationElement))
    }

    @Test("Falls back to CoreWLAN when beacon parser is unavailable")
    func fallsBackToCoreWLANWhenBeaconParserUnavailable() {
        let security = parser.parse(
            nil,
            coreWLANClassifications: [.wpa3Transition, .wpa3Personal]
        )

        #expect(security.kind == .wpa2Wpa3Personal)
        #expect(security.sourcePriority == [.coreWLAN])
        #expect(security.coreWlanClassifications == [.wpa3Personal, .wpa3Transition])
        #expect(security.detailLines.contains("Source: CoreWLAN fallback"))
    }

    @Test("Falls back to insecure legacy security for CoreWLAN WEP")
    func fallsBackToInsecureLegacySecurityForCoreWLANWEP() {
        let security = parser.parse(nil, coreWLANClassifications: [.wep])

        #expect(security.kind == .insecureLegacySecurity)
        #expect(security.displayName == "Insecure legacy security")
        #expect(security.detailLines.contains("Source: CoreWLAN fallback"))
    }

    private func rsnElement(
        groupCipherType: UInt8 = 4,
        pairwiseCipherTypes: [UInt8] = [4],
        akmTypes: [UInt8] = [],
        groupCipherSelector: [UInt8]? = nil,
        pairwiseCipherSelectors: [[UInt8]]? = nil,
        akmSelectors: [[UInt8]]? = nil,
        pmfCapable: Bool? = nil,
        pmfRequired: Bool? = nil,
        groupManagementCipherType: UInt8? = nil,
        groupManagementCipherSelector: [UInt8]? = nil
    ) -> Data {
        let resolvedGroupCipherSelector = groupCipherSelector ?? [0x00, 0x0f, 0xac, groupCipherType]
        let resolvedPairwiseCipherSelectors = pairwiseCipherSelectors
            ?? pairwiseCipherTypes.map { [0x00, 0x0f, 0xac, $0] }
        let resolvedAKMSelectors = akmSelectors
            ?? akmTypes.map { [0x00, 0x0f, 0xac, $0] }
        var body: [UInt8] = [
            0x01, 0x00,
        ]
        body.append(contentsOf: resolvedGroupCipherSelector)

        body.append(UInt8(resolvedPairwiseCipherSelectors.count))
        body.append(0x00)

        for selector in resolvedPairwiseCipherSelectors {
            body.append(contentsOf: selector)
        }

        body.append(UInt8(resolvedAKMSelectors.count))
        body.append(0x00)

        for selector in resolvedAKMSelectors {
            body.append(contentsOf: selector)
        }

        if pmfCapable != nil || pmfRequired != nil || groupManagementCipherType != nil || groupManagementCipherSelector != nil {
            var capabilities: UInt16 = 0
            if pmfRequired == true {
                capabilities |= 1 << 6
            }
            if pmfCapable == true {
                capabilities |= 1 << 7
            }
            body.append(UInt8(capabilities & 0xff))
            body.append(UInt8(capabilities >> 8))
        }

        if let groupManagementCipherSelector {
            body.append(contentsOf: [0x00, 0x00])
            body.append(contentsOf: groupManagementCipherSelector)
        } else if let groupManagementCipherType {
            body.append(contentsOf: [0x00, 0x00])
            body.append(contentsOf: [0x00, 0x0f, 0xac, groupManagementCipherType])
        }

        return Data([48, UInt8(body.count)] + body)
    }

    private func wpaVendorElement() -> Data {
        Data([221, 4, 0x00, 0x50, 0xf2, 0x01])
    }
}
