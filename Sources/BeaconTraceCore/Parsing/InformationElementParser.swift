import Foundation

public struct InformationElementParser: Sendable {
    public init() {}

    public func parse(
        _ data: Data?,
        coreWLANClassifications: Set<CoreWlanSecurityClassification> = []
    ) -> SecurityInfo {
        guard let data, !data.isEmpty else {
            if !coreWLANClassifications.isEmpty {
                return SecurityInfo(
                    kind: fallbackSecurityKind(from: coreWLANClassifications),
                    hasWPAInformationElement: false,
                    hasRSNInformationElement: false,
                    isTransitionMode: coreWLANClassifications.contains(.wpa3Transition)
                        || coreWLANClassifications.contains(.oweTransition),
                    coreWlanClassifications: coreWLANClassifications,
                    sourcePriority: [.coreWLAN]
                )
            }

            return SecurityInfo(
                kind: .open,
                hasWPAInformationElement: false,
                hasRSNInformationElement: false
            )
        }

        var offset = data.startIndex
        var hasWPA = false
        var hasRSN = false
        var malformed = false
        var akmSuites: [AKMSuite] = []
        var pairwiseCiphers: [CipherSuite] = []
        var groupCipher: CipherSuite?
        var groupManagementCipher: CipherSuite?
        var pmfCapable: Bool?
        var pmfRequired: Bool?
        var rawSuiteSelectors: [RawSuiteSelector] = []

        while offset < data.endIndex {
            guard offset + 2 <= data.endIndex else {
                malformed = true
                break
            }

            let elementID = data[offset]
            let length = Int(data[offset + 1])
            let bodyStart = offset + 2
            let bodyEnd = bodyStart + length

            guard bodyEnd <= data.endIndex else {
                malformed = true
                break
            }

            let body = data[bodyStart..<bodyEnd]

            if elementID == 48 {
                hasRSN = true
                let parsed = parseRSN(body)
                malformed = malformed || parsed.malformed
                akmSuites.append(contentsOf: parsed.akmSuites)
                pairwiseCiphers.append(contentsOf: parsed.pairwiseCiphers)
                groupCipher = parsed.groupCipher ?? groupCipher
                groupManagementCipher = parsed.groupManagementCipher ?? groupManagementCipher
                pmfCapable = parsed.pmfCapable ?? pmfCapable
                pmfRequired = parsed.pmfRequired ?? pmfRequired
                rawSuiteSelectors.append(contentsOf: parsed.rawSuiteSelectors)
            } else if elementID == 221, isWPAInformationElement(body) {
                hasWPA = true
            }

            offset = bodyEnd
        }

        let uniqueAKMSuites = unique(akmSuites)
        let uniquePairwiseCiphers = unique(pairwiseCiphers)
        let uniqueRawSuiteSelectors = unique(rawSuiteSelectors)
        let parsedKind = securityKind(
            hasWPA: hasWPA,
            hasRSN: hasRSN,
            malformed: malformed,
            akmSuites: uniqueAKMSuites,
            pairwiseCiphers: uniquePairwiseCiphers,
            groupCipher: groupCipher,
            groupManagementCipher: groupManagementCipher,
            pmfCapable: pmfCapable,
            pmfRequired: pmfRequired
        )
        let kind = if malformed, !coreWLANClassifications.isEmpty {
            fallbackSecurityKind(from: coreWLANClassifications)
        } else {
            parsedKind
        }
        let warnings = warnings(
            malformed: malformed,
            rawSuiteSelectors: uniqueRawSuiteSelectors,
            kind: kind
        )
        let sourcePriority: [SecurityDataSource] = if malformed, !coreWLANClassifications.isEmpty {
            [.coreWLANInformationElements, .coreWLAN]
        } else {
            [.coreWLANInformationElements]
        }

        return SecurityInfo(
            kind: kind,
            hasWPAInformationElement: hasWPA,
            hasRSNInformationElement: hasRSN,
            akmSuites: uniqueAKMSuites,
            pairwiseCiphers: uniquePairwiseCiphers,
            groupCipher: groupCipher,
            groupManagementCipher: groupManagementCipher,
            pmfCapable: pmfCapable,
            pmfRequired: pmfRequired,
            isTransitionMode: isTransitionMode(kind: kind),
            rawSuiteSelectors: uniqueRawSuiteSelectors,
            warnings: warnings,
            coreWlanClassifications: coreWLANClassifications,
            sourcePriority: sourcePriority
        )
    }

    private func parseRSN(_ body: Data.SubSequence) -> (
        akmSuites: [AKMSuite],
        pairwiseCiphers: [CipherSuite],
        groupCipher: CipherSuite?,
        groupManagementCipher: CipherSuite?,
        pmfCapable: Bool?,
        pmfRequired: Bool?,
        rawSuiteSelectors: [RawSuiteSelector],
        malformed: Bool
    ) {
        let bytes = Array(body)
        guard bytes.count >= 8 else {
            return ([], [], nil, nil, nil, nil, [], true)
        }

        var index = 2
        var pairwiseCiphers: [CipherSuite] = []
        var akmSuites: [AKMSuite] = []
        var rawSuiteSelectors: [RawSuiteSelector] = []

        let groupCipherSelector = ArraySlice(bytes[index..<index + 4])
        let groupCipher = cipherSuite(groupCipherSelector)
        appendUnknownSelector(groupCipherSelector, role: .groupCipher, to: &rawSuiteSelectors)
        index += 4

        guard index + 2 <= bytes.count else {
            return (akmSuites, pairwiseCiphers, groupCipher, nil, nil, nil, rawSuiteSelectors, true)
        }

        let pairwiseCount = Int(bytes[index]) | (Int(bytes[index + 1]) << 8)
        index += 2

        guard index + pairwiseCount * 4 <= bytes.count else {
            return (akmSuites, pairwiseCiphers, groupCipher, nil, nil, nil, rawSuiteSelectors, true)
        }

        for _ in 0..<pairwiseCount {
            let selector = ArraySlice(bytes[index..<index + 4])
            pairwiseCiphers.append(cipherSuite(selector))
            appendUnknownSelector(selector, role: .pairwiseCipher, to: &rawSuiteSelectors)
            index += 4
        }

        guard index + 2 <= bytes.count else {
            return (akmSuites, pairwiseCiphers, groupCipher, nil, nil, nil, rawSuiteSelectors, true)
        }

        let akmCount = Int(bytes[index]) | (Int(bytes[index + 1]) << 8)
        index += 2

        guard index + akmCount * 4 <= bytes.count else {
            return (akmSuites, pairwiseCiphers, groupCipher, nil, nil, nil, rawSuiteSelectors, true)
        }

        for _ in 0..<akmCount {
            let selector = ArraySlice(bytes[index..<index + 4])
            akmSuites.append(akmSuite(selector))
            appendUnknownSelector(selector, role: .akm, to: &rawSuiteSelectors)
            index += 4
        }

        var pmfCapable: Bool?
        var pmfRequired: Bool?
        if index + 2 <= bytes.count {
            let capabilities = UInt16(bytes[index]) | (UInt16(bytes[index + 1]) << 8)
            pmfRequired = capabilities & (1 << 6) != 0
            pmfCapable = capabilities & (1 << 7) != 0
            index += 2
        }

        var groupManagementCipher: CipherSuite?
        if index + 2 <= bytes.count {
            let pmkidCount = Int(bytes[index]) | (Int(bytes[index + 1]) << 8)
            index += 2

            guard index + pmkidCount * 16 <= bytes.count else {
                return (
                    akmSuites,
                    pairwiseCiphers,
                    groupCipher,
                    nil,
                    pmfCapable,
                    pmfRequired,
                    rawSuiteSelectors,
                    true
                )
            }

            index += pmkidCount * 16
        }

        if index + 4 <= bytes.count {
            let selector = ArraySlice(bytes[index..<index + 4])
            groupManagementCipher = cipherSuite(selector)
            appendUnknownSelector(selector, role: .groupManagementCipher, to: &rawSuiteSelectors)
        }

        return (
            akmSuites,
            pairwiseCiphers,
            groupCipher,
            groupManagementCipher,
            pmfCapable,
            pmfRequired,
            rawSuiteSelectors,
            false
        )
    }

    private func isWPAInformationElement(_ body: Data.SubSequence) -> Bool {
        let bytes = Array(body)
        return bytes.count >= 4
            && bytes[0] == 0x00
            && bytes[1] == 0x50
            && bytes[2] == 0xf2
            && bytes[3] == 0x01
    }

    private func akmSuite(_ bytes: ArraySlice<UInt8>) -> AKMSuite {
        guard bytes.count == 4, hasRSNOUI(bytes) else {
            return .unknown
        }

        switch bytes.last {
        case 1, 3, 5:
            return .enterprise
        case 2:
            return .psk
        case 8:
            return .sae
        case 12:
            return .suiteB192
        case 18:
            return .owe
        case 24:
            return .saeExtKey
        case 25:
            return .ftSaeExtKey
        default:
            return .unknown
        }
    }

    private func cipherSuite(_ bytes: ArraySlice<UInt8>) -> CipherSuite {
        guard bytes.count == 4, hasRSNOUI(bytes) else {
            return .unknown
        }

        switch bytes.last {
        case 2:
            return .tkip
        case 4:
            return .ccmp
        case 9:
            return .gcmp256
        case 12:
            return .bipGmac256
        default:
            return .unknown
        }
    }

    private func securityKind(
        hasWPA: Bool,
        hasRSN: Bool,
        malformed: Bool,
        akmSuites: [AKMSuite],
        pairwiseCiphers: [CipherSuite],
        groupCipher: CipherSuite?,
        groupManagementCipher: CipherSuite?,
        pmfCapable: Bool?,
        pmfRequired: Bool?
    ) -> SecurityKind {
        if malformed {
            return .unknown
        }

        if hasWPA {
            guard hasRSN else {
                return .wpaPersonal
            }

            let rsnKind = securityKind(
                hasWPA: false,
                hasRSN: true,
                malformed: false,
                akmSuites: akmSuites,
                pairwiseCiphers: pairwiseCiphers,
                groupCipher: groupCipher,
                groupManagementCipher: groupManagementCipher,
                pmfCapable: pmfCapable,
                pmfRequired: pmfRequired
            )

            return rsnKind == .wpa2Personal ? .wpaWpa2Personal : rsnKind
        }

        guard hasRSN else {
            return .open
        }

        let suiteSet = Set(akmSuites)
        if suiteSet.contains(.enterprise), suiteSet.contains(.suiteB192), pmfCapable == true, pmfRequired == false {
            return .wpa2Wpa3Enterprise
        }

        if suiteSet.contains(.suiteB192) {
            if pairwiseCiphers == [.gcmp256],
               groupCipher == .gcmp256,
               groupManagementCipher == .bipGmac256,
               pmfCapable == true,
               pmfRequired == true {
                return .wpa3Enterprise192Bit
            }

            return .unsupportedOrUnrecognizedRSN
        }

        if suiteSet.contains(.saeExtKey) || suiteSet.contains(.ftSaeExtKey) || suiteSet.contains(.unknown) {
            return .unsupportedOrUnrecognizedRSN
        }

        if suiteSet.contains(.sae), suiteSet.contains(.psk) {
            return pmfCapable == true && pmfRequired == false ? .wpa2Wpa3Personal : .unsupportedOrUnrecognizedRSN
        }

        if suiteSet.contains(.sae) {
            return pmfCapable == true && pmfRequired == true ? .wpa3Personal : .unsupportedOrUnrecognizedRSN
        }

        if suiteSet.contains(.psk) {
            return .wpa2Personal
        }

        if suiteSet.contains(.enterprise) {
            return .wpa2Enterprise
        }

        if suiteSet.contains(.owe) {
            return .owe
        }

        return .unknown
    }

    private func unique<T: Hashable>(_ values: [T]) -> [T] {
        var seen: Set<T> = []
        return values.filter { seen.insert($0).inserted }
    }

    private func appendUnknownSelector(
        _ selector: ArraySlice<UInt8>,
        role: SuiteSelectorRole,
        to rawSuiteSelectors: inout [RawSuiteSelector]
    ) {
        guard selector.count == 4, selector.last != nil else {
            return
        }

        if role == .akm {
            guard akmSuite(selector) == .unknown else {
                return
            }
        } else {
            guard cipherSuite(selector) == .unknown else {
                return
            }
        }

        rawSuiteSelectors.append(RawSuiteSelector(
            oui: Array(selector.prefix(3)),
            suiteType: selector[selector.index(selector.startIndex, offsetBy: 3)],
            role: role
        ))
    }

    private func fallbackSecurityKind(from classifications: Set<CoreWlanSecurityClassification>) -> SecurityKind {
        if classifications.contains(.oweTransition) {
            return .enhancedOpenTransition
        }

        if classifications.contains(.wep) {
            return .insecureLegacySecurity
        }

        if classifications.contains(.owe) {
            return .owe
        }

        if classifications.contains(.wpa3Transition) {
            return .wpa2Wpa3Personal
        }

        if classifications.contains(.wpa3Enterprise), classifications.contains(.wpaEnterprise) || classifications.contains(.wpa2Enterprise) {
            return .wpa2Wpa3Enterprise
        }

        if classifications.contains(.wpa3Enterprise) {
            return .wpa3Enterprise
        }

        if classifications.contains(.wpa3Personal) {
            return .wpa3Personal
        }

        if classifications.contains(.wpa2Enterprise) || classifications.contains(.wpaEnterprise) {
            return .wpa2Enterprise
        }

        if classifications.contains(.wpa2Personal) {
            return .wpa2Personal
        }

        if classifications.contains(.wpaPersonal) || classifications.contains(.wpaPersonalMixed) {
            return .wpaPersonal
        }

        if classifications.contains(.open) {
            return .open
        }

        return .unknown
    }

    private func isTransitionMode(kind: SecurityKind) -> Bool {
        kind == .wpa2Wpa3Personal || kind == .wpa2Wpa3Enterprise || kind == .enhancedOpenTransition
    }

    private func warnings(
        malformed: Bool,
        rawSuiteSelectors: [RawSuiteSelector],
        kind: SecurityKind
    ) -> [SecurityWarning] {
        var warnings: [SecurityWarning] = []
        if malformed {
            warnings.append(.malformedInformationElement)
        }

        warnings.append(contentsOf: rawSuiteSelectors.map(SecurityWarning.unknownSuiteSelector))

        if kind == .unsupportedOrUnrecognizedRSN {
            warnings.append(.pmfRequiredMissing)
        }

        return unique(warnings)
    }

    private func hasRSNOUI(_ bytes: ArraySlice<UInt8>) -> Bool {
        bytes.count == 4
            && bytes[bytes.startIndex] == 0x00
            && bytes[bytes.index(bytes.startIndex, offsetBy: 1)] == 0x0f
            && bytes[bytes.index(bytes.startIndex, offsetBy: 2)] == 0xac
    }
}
