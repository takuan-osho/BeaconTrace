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

    @Test("Falls back to CoreWLAN when security IEs are redacted")
    func fallsBackToCoreWLANWhenSecurityInformationElementsAreRedacted() {
        let data = Data([0, 3, 0x01, 0x02, 0x03])

        let security = parser.parse(data, coreWLANClassifications: [.wpa2Personal])

        #expect(security.kind == .wpa2Personal)
        #expect(!security.hasWPAInformationElement)
        #expect(!security.hasRSNInformationElement)
        #expect(security.sourcePriority == [.coreWLANInformationElements, .coreWLAN])
        #expect(security.detailLines.contains("Source: CoreWLAN fallback"))
    }

    @Test("Classifies WPA vendor information element")
    func classifiesWPA() {
        let data = wpaVendorElement()

        let security = parser.parse(data)

        #expect(security.kind == .wpaPersonal)
        #expect(security.displayName == "WPA-Personal")
        #expect(security.hasWPAInformationElement)
        #expect(security.akmSuites == [.psk])
        #expect(security.pairwiseCiphers == [.tkip])
    }

    @Test("Classifies WPA enterprise vendor information element")
    func classifiesWPAEnterprise() {
        let security = parser.parse(wpaVendorElement(akmType: 1))

        #expect(security.kind == .wpaEnterprise)
        #expect(security.displayName == "WPA-Enterprise")
        #expect(security.akmSuites == [.enterprise])
    }

    @Test("Classifies mixed WPA and WPA2 personal")
    func classifiesMixedWPAAndWPA2Personal() {
        let data = wpaVendorElement() + rsnElement(akmTypes: [2])

        let security = parser.parse(data)

        #expect(security.kind == .wpaWpa2Personal)
        #expect(security.displayName == "WPA/WPA2-Personal")
        #expect(security.hasWPAInformationElement)
        #expect(security.hasRSNInformationElement)
        #expect(security.pairwiseCiphers.contains(.tkip))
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

    @Test("Preserves RSN group cipher when WPA vendor IE follows RSN")
    func preservesRSNGroupCipherWhenWPAVendorIEFollowsRSN() {
        let data = rsnElement(groupCipherType: 4, akmTypes: [2]) + wpaVendorElement()

        let security = parser.parse(data)

        #expect(security.kind == .wpaWpa2Personal)
        #expect(security.groupCipher == .ccmp)
        #expect(security.detailLines.contains("Group cipher: CCMP-128"))
    }

    @Test("Rejects malformed WPA vendor information element")
    func rejectsMalformedWPAVendorInformationElement() {
        let security = parser.parse(Data([221, 6, 0x00, 0x50, 0xf2, 0x01, 0x01, 0x00]))

        #expect(security.kind == .unknown)
        #expect(security.hasWPAInformationElement)
        #expect(security.warnings.contains(.malformedInformationElement))
    }

    @Test("Rejects WPA vendor information element trailing bytes")
    func rejectsWPAVendorInformationElementTrailingBytes() {
        let security = parser.parse(wpaVendorElement(trailingBytes: [0xff]))

        #expect(security.kind == .unknown)
        #expect(security.hasWPAInformationElement)
        #expect(security.warnings.contains(.malformedInformationElement))
    }

    @Test("Rejects unsupported WPA vendor version")
    func rejectsUnsupportedWPAVendorVersion() {
        let security = parser.parse(wpaVendorElement(version: 2))

        #expect(security.kind == .unknown)
        #expect(security.hasWPAInformationElement)
        #expect(security.warnings.contains(.malformedInformationElement))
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

    @Test("Keeps WPA2 enterprise RSN when base 802.1X requires PMF")
    func keepsWPA2EnterpriseWhenBase8021XRequiresPMF() {
        let data = rsnElement(akmTypes: [1], pmfCapable: true, pmfRequired: true)

        let security = parser.parse(data)

        #expect(security.kind == .wpa2Enterprise)
        #expect(security.displayName == "WPA2-Enterprise")
        #expect(security.pmfRequired == true)
    }

    @Test("Classifies WPA3 enterprise RSN from SHA256 802.1X AKM with PMF required")
    func classifiesWPA3EnterpriseFromSHA256EnterpriseAKMWithPMFRequired() {
        let data = rsnElement(akmTypes: [5], pmfCapable: true, pmfRequired: true)

        let security = parser.parse(data)

        #expect(security.kind == .wpa3Enterprise)
        #expect(security.displayName == "WPA3-Enterprise")
        #expect(security.akmSuites == [.enterpriseSHA256])
        #expect(security.pmfRequired == true)
    }

    @Test("Classifies mixed WPA and WPA2 enterprise")
    func classifiesMixedWPAAndWPA2Enterprise() {
        let data = wpaVendorElement(akmType: 1) + rsnElement(akmTypes: [1])

        let security = parser.parse(data)

        #expect(security.kind == .wpaWpa2Enterprise)
        #expect(security.displayName == "WPA/WPA2-Enterprise")
        #expect(security.pairwiseCiphers.contains(.tkip))
    }

    @Test("Classifies mixed WPA personal and WPA2 enterprise from RSN evidence")
    func classifiesMixedWPAPersonalAndWPA2EnterpriseFromRSNEvidence() {
        let data = wpaVendorElement(akmType: 2) + rsnElement(akmTypes: [1])

        let security = parser.parse(data)

        #expect(security.kind == .wpaWpa2Enterprise)
        #expect(security.akmSuites.contains(.psk))
        #expect(security.akmSuites.contains(.enterprise))
    }

    @Test("Rejects incomplete WPA3 enterprise 192-bit transition-looking RSN")
    func rejectsIncompleteWPA3Enterprise192BitTransitionLookingRSN() {
        let data = rsnElement(akmTypes: [1, 12], pmfCapable: true, pmfRequired: false)

        let security = parser.parse(data)

        #expect(security.kind == .unsupportedOrUnrecognizedRSN)
        #expect(!security.isTransitionMode)
        #expect(security.warnings.contains(.incompleteEnterprise192Bit))
    }

    @Test("Rejects incomplete WPA3 enterprise 192-bit even with SHA256 transition AKM")
    func rejectsIncompleteWPA3Enterprise192BitEvenWithSHA256TransitionAKM() {
        let data = rsnElement(akmTypes: [1, 5, 12], pmfCapable: true, pmfRequired: false)

        let security = parser.parse(data)

        #expect(security.kind == .unsupportedOrUnrecognizedRSN)
        #expect(!security.isTransitionMode)
        #expect(security.warnings.contains(.incompleteEnterprise192Bit))
    }

    @Test("Classifies WPA2 WPA3 enterprise transition with SHA256 enterprise AKM")
    func classifiesWPA2WPA3EnterpriseTransitionWithSHA256EnterpriseAKM() {
        let data = rsnElement(akmTypes: [1, 5], pmfCapable: true, pmfRequired: false)

        let security = parser.parse(data)

        #expect(security.kind == .wpa2Wpa3Enterprise)
        #expect(security.akmSuites == [.enterprise, .enterpriseSHA256])
        #expect(security.isTransitionMode)
    }

    @Test("Classifies OWE RSN")
    func classifiesOWE() {
        let data = rsnElement(akmTypes: [18], pmfCapable: true, pmfRequired: true)

        let security = parser.parse(data)

        #expect(security.kind == .owe)
        #expect(security.displayName == "Enhanced Open")
        #expect(security.detailLines.contains("Authentication: Unauthenticated encryption"))
        #expect(security.detailLines.contains("Password: Not required"))
    }

    @Test("Rejects OWE RSN without PMF required")
    func rejectsOWEWithoutPMFRequired() {
        let data = rsnElement(akmTypes: [18])

        let security = parser.parse(data)

        #expect(security.kind == .unsupportedOrUnrecognizedRSN)
        #expect(security.warnings.contains(.pmfRequiredMissing))
    }

    @Test("Rejects mixed OWE with personal AKM")
    func rejectsMixedOWEWithPersonalAKM() {
        let data = rsnElement(akmTypes: [18, 2])

        let security = parser.parse(data)

        #expect(security.kind == .unsupportedOrUnrecognizedRSN)
        #expect(!security.warnings.contains(.pmfRequiredMissing))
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

    @Test("Skips PMKIDs before parsing group management cipher")
    func skipsPMKIDsBeforeParsingGroupManagementCipher() {
        let data = rsnElement(
            groupCipherType: 9,
            pairwiseCipherTypes: [9],
            akmTypes: [12],
            pmfCapable: true,
            pmfRequired: true,
            groupManagementCipherType: 12,
            pmkids: [Array(repeating: 0xaa, count: 16)]
        )

        let security = parser.parse(data)

        #expect(security.kind == .wpa3Enterprise192Bit)
        #expect(security.groupManagementCipher == .bipGmac256)
    }

    @Test("Parses BIP CMAC 128 group management cipher")
    func parsesBIPCMAC128GroupManagementCipher() {
        let data = rsnElement(
            akmTypes: [2],
            pmfCapable: true,
            pmfRequired: true,
            groupManagementCipherType: 6
        )

        let security = parser.parse(data)

        #expect(security.groupManagementCipher == .bipCmac128)
        #expect(security.detailLines.contains("Group management: BIP-CMAC-128"))
        #expect(!security.warnings.contains(.unknownSuiteSelector(
            RawSuiteSelector(oui: [0x00, 0x0f, 0xac], suiteType: 6, role: .groupManagementCipher)
        )))
    }

    @Test("Preserves BIP CMAC 128 selector as unknown outside group management cipher")
    func preservesBIPCMAC128SelectorAsUnknownOutsideGroupManagementCipher() {
        let pairwiseSelector = RawSuiteSelector(oui: [0x00, 0x0f, 0xac], suiteType: 6, role: .pairwiseCipher)
        let pairwiseSecurity = parser.parse(rsnElement(pairwiseCipherTypes: [6], akmTypes: [2]))

        #expect(pairwiseSecurity.pairwiseCiphers == [.unknown])
        #expect(pairwiseSecurity.rawSuiteSelectors.contains(pairwiseSelector))
        #expect(pairwiseSecurity.warnings.contains(.unknownSuiteSelector(pairwiseSelector)))
        #expect(!pairwiseSecurity.detailLines.contains("Pairwise: BIP-CMAC-128"))

        let groupSelector = RawSuiteSelector(oui: [0x00, 0x0f, 0xac], suiteType: 6, role: .groupCipher)
        let groupSecurity = parser.parse(rsnElement(groupCipherType: 6, akmTypes: [2]))

        #expect(groupSecurity.groupCipher == .unknown)
        #expect(groupSecurity.rawSuiteSelectors.contains(groupSelector))
        #expect(groupSecurity.warnings.contains(.unknownSuiteSelector(groupSelector)))
        #expect(!groupSecurity.detailLines.contains("Group cipher: BIP-CMAC-128"))
    }

    @Test("Marks truncated PMKID list as malformed")
    func marksTruncatedPMKIDListAsMalformed() {
        let data = rsnElement(
            akmTypes: [12],
            pmfCapable: true,
            pmfRequired: true,
            pmkidCountOverride: 1,
            pmkids: []
        )

        let security = parser.parse(data, coreWLANClassifications: [.wpa3Enterprise])

        #expect(security.kind == .wpa3Enterprise)
        #expect(security.warnings.contains(.malformedInformationElement))
    }

    @Test("Marks same RSN capability tail as malformed")
    func marksSameRSNCapabilityTailAsMalformed() {
        let data = element(rsnElement(akmTypes: [2]), appendingBodyTail: [0x80])

        let security = parser.parse(data, coreWLANClassifications: [.wpa2Personal])

        #expect(security.kind == .wpa2Personal)
        #expect(security.warnings.contains(.malformedInformationElement))
    }

    @Test("Marks same RSN group management tail as malformed")
    func marksSameRSNGroupManagementTailAsMalformed() {
        let data = element(
            rsnElement(akmTypes: [12], pmfCapable: true, pmfRequired: true, pmkidCountOverride: 0),
            appendingBodyTail: [0x00, 0x0f, 0xac]
        )

        let security = parser.parse(data, coreWLANClassifications: [.wpa3Enterprise])

        #expect(security.kind == .wpa3Enterprise)
        #expect(security.warnings.contains(.malformedInformationElement))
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
        #expect(!security.warnings.contains(.pmfRequiredMissing))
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
        #expect(!security.warnings.contains(.pmfRequiredMissing))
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

    @Test("Rejects unsupported RSN version")
    func rejectsUnsupportedRSNVersion() {
        let data = rsnElement(version: 2, akmTypes: [2])

        let security = parser.parse(data)

        #expect(security.kind == .unknown)
        #expect(security.warnings.contains(.malformedInformationElement))
    }

    @Test("Falls back to CoreWLAN for truncated top-level IE")
    func fallsBackToCoreWLANForTruncatedTopLevelInformationElement() {
        let data = Data([48, 10, 0x01, 0x00, 0x00])

        let security = parser.parse(data, coreWLANClassifications: [.wpa2Personal])

        #expect(security.kind == .wpa2Personal)
        #expect(security.sourcePriority == [.coreWLANInformationElements, .coreWLAN])
        #expect(security.warnings.contains(.malformedInformationElement))
    }

    @Test("Marks truncated top-level IE as malformed without CoreWLAN fallback")
    func marksTruncatedTopLevelInformationElementMalformedWithoutCoreWLANFallback() {
        let data = Data([48, 10, 0x01, 0x00, 0x00])

        let security = parser.parse(data)

        #expect(security.kind == .unknown)
        #expect(security.sourcePriority == [.coreWLANInformationElements])
        #expect(security.warnings.contains(.malformedInformationElement))
    }

    @Test("Marks truncated RSN capability tail as malformed")
    func marksTruncatedRSNCapabilityTailAsMalformed() {
        let data = rsnElement(akmTypes: [2]) + Data([48, 1, 0x80])

        let security = parser.parse(data, coreWLANClassifications: [.wpa2Personal])

        #expect(security.kind == .wpa2Personal)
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

    @Test("Falls back to CoreWLAN mixed classifications")
    func fallsBackToCoreWLANMixedClassifications() {
        #expect(parser.parse(nil, coreWLANClassifications: [.wpaPersonalMixed]).kind == .wpaWpa2Personal)
        #expect(parser.parse(nil, coreWLANClassifications: [.wpaEnterpriseMixed]).kind == .wpaWpa2Enterprise)
        #expect(parser.parse(nil, coreWLANClassifications: [.wpaEnterprise]).kind == .wpaEnterprise)
    }

    @Test("Falls back to CoreWLAN OWE transition")
    func fallsBackToCoreWLANOWETransition() {
        let security = parser.parse(nil, coreWLANClassifications: [.oweTransition])

        #expect(security.kind == .enhancedOpenTransition)
        #expect(security.isTransitionMode)
        #expect(security.sourcePriority == [.coreWLAN])
        #expect(security.detailLines.contains("Source: CoreWLAN fallback"))
    }

    @Test("Falls back to CoreWLAN OWE transition when security IEs are redacted")
    func fallsBackToCoreWLANOWETransitionWhenSecurityIEsAreRedacted() {
        let security = parser.parse(
            Data([0, 3, 0x01, 0x02, 0x03]),
            coreWLANClassifications: [.oweTransition]
        )

        #expect(security.kind == .enhancedOpenTransition)
        #expect(security.isTransitionMode)
        #expect(security.sourcePriority == [.coreWLANInformationElements, .coreWLAN])
    }

    @Test("Falls back to CoreWLAN OWE when security IEs are redacted")
    func fallsBackToCoreWLANOWEWhenSecurityIEsAreRedacted() {
        let security = parser.parse(
            Data([0, 3, 0x01, 0x02, 0x03]),
            coreWLANClassifications: [.owe]
        )

        #expect(security.kind == .owe)
        #expect(security.sourcePriority == [.coreWLANInformationElements, .coreWLAN])
        #expect(security.detailEvidence.contains(.unauthenticatedEncryption))
    }

    @Test("Falls back to CoreWLAN WPA3 enterprise")
    func fallsBackToCoreWLANWPA3Enterprise() {
        let security = parser.parse(nil, coreWLANClassifications: [.wpa3Enterprise])

        #expect(security.kind == .wpa3Enterprise)
        #expect(security.sourcePriority == [.coreWLAN])
    }

    @Test("Falls back to CoreWLAN WPA3 enterprise when security IEs are redacted")
    func fallsBackToCoreWLANWPA3EnterpriseWhenSecurityIEsAreRedacted() {
        let security = parser.parse(
            Data([0, 3, 0x01, 0x02, 0x03]),
            coreWLANClassifications: [.wpa3Enterprise]
        )

        #expect(security.kind == .wpa3Enterprise)
        #expect(security.sourcePriority == [.coreWLANInformationElements, .coreWLAN])
    }

    @Test("Falls back to CoreWLAN WPA2 WPA3 enterprise transition")
    func fallsBackToCoreWLANWPA2WPA3EnterpriseTransition() {
        let security = parser.parse(nil, coreWLANClassifications: [.wpa2Enterprise, .wpa3Enterprise])

        #expect(security.kind == .wpa2Wpa3Enterprise)
        #expect(security.isTransitionMode)
    }

    private func rsnElement(
        version: UInt8 = 1,
        groupCipherType: UInt8 = 4,
        pairwiseCipherTypes: [UInt8] = [4],
        akmTypes: [UInt8] = [],
        groupCipherSelector: [UInt8]? = nil,
        pairwiseCipherSelectors: [[UInt8]]? = nil,
        akmSelectors: [[UInt8]]? = nil,
        pmfCapable: Bool? = nil,
        pmfRequired: Bool? = nil,
        groupManagementCipherType: UInt8? = nil,
        groupManagementCipherSelector: [UInt8]? = nil,
        pmkidCountOverride: Int? = nil,
        pmkids: [[UInt8]] = []
    ) -> Data {
        let resolvedGroupCipherSelector = groupCipherSelector ?? [0x00, 0x0f, 0xac, groupCipherType]
        let resolvedPairwiseCipherSelectors = pairwiseCipherSelectors
            ?? pairwiseCipherTypes.map { [0x00, 0x0f, 0xac, $0] }
        let resolvedAKMSelectors = akmSelectors
            ?? akmTypes.map { [0x00, 0x0f, 0xac, $0] }
        var body: [UInt8] = [
            version, 0x00,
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
            appendPMKIDs(to: &body, countOverride: pmkidCountOverride, pmkids: pmkids)
            body.append(contentsOf: groupManagementCipherSelector)
        } else if let groupManagementCipherType {
            appendPMKIDs(to: &body, countOverride: pmkidCountOverride, pmkids: pmkids)
            body.append(contentsOf: [0x00, 0x0f, 0xac, groupManagementCipherType])
        } else if pmkidCountOverride != nil || !pmkids.isEmpty {
            appendPMKIDs(to: &body, countOverride: pmkidCountOverride, pmkids: pmkids)
        }

        return Data([48, UInt8(body.count)] + body)
    }

    private func wpaVendorElement(
        version: UInt8 = 1,
        akmType: UInt8 = 2,
        pairwiseCipherType: UInt8 = 2,
        trailingBytes: [UInt8] = []
    ) -> Data {
        let body: [UInt8] = [
            0x00, 0x50, 0xf2, 0x01,
            version, 0x00,
            0x00, 0x50, 0xf2, 0x02,
            0x01, 0x00,
            0x00, 0x50, 0xf2, pairwiseCipherType,
            0x01, 0x00,
            0x00, 0x50, 0xf2, akmType
        ] + trailingBytes
        return Data([221, UInt8(body.count)] + body)
    }

    private func element(_ element: Data, appendingBodyTail tail: [UInt8]) -> Data {
        var bytes = Array(element)
        bytes[1] += UInt8(tail.count)
        bytes.append(contentsOf: tail)
        return Data(bytes)
    }

    private func appendPMKIDs(to body: inout [UInt8], countOverride: Int?, pmkids: [[UInt8]]) {
        let count = countOverride ?? pmkids.count
        body.append(UInt8(count))
        body.append(0x00)
        for pmkid in pmkids {
            body.append(contentsOf: pmkid)
        }
    }
}
