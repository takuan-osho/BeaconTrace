import Foundation

public struct InformationElementParser: Sendable {
    public init() {}

    public func parse(
        _ data: Data?,
        coreWLANClassifications: Set<CoreWlanSecurityClassification> = []
    ) -> SecurityInfo {
        guard let data, !data.isEmpty else {
            if !coreWLANClassifications.isEmpty {
                let kind = fallbackSecurityKind(from: coreWLANClassifications)
                return SecurityInfo(
                    kind: kind,
                    hasWPAInformationElement: false,
                    hasRSNInformationElement: false,
                    isTransitionMode: isTransitionMode(kind: kind),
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
        var rsnAKMSuites: [AKMSuite] = []
        var rsnPairwiseCiphers: [CipherSuite] = []
        var wpaAKMSuites: [AKMSuite] = []
        var groupCipher: CipherSuite?
        var rsnGroupCipher: CipherSuite?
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
                rsnAKMSuites.append(contentsOf: parsed.akmSuites)
                rsnPairwiseCiphers.append(contentsOf: parsed.pairwiseCiphers)
                groupCipher = parsed.groupCipher ?? groupCipher
                rsnGroupCipher = parsed.groupCipher ?? rsnGroupCipher
                groupManagementCipher = parsed.groupManagementCipher ?? groupManagementCipher
                pmfCapable = parsed.pmfCapable ?? pmfCapable
                pmfRequired = parsed.pmfRequired ?? pmfRequired
                rawSuiteSelectors.append(contentsOf: parsed.rawSuiteSelectors)
            } else if elementID == 221, hasWPAOUIAndType(body) {
                hasWPA = true
                let parsed = parseWPA(body)
                malformed = malformed || parsed.malformed
                akmSuites.append(contentsOf: parsed.akmSuites)
                pairwiseCiphers.append(contentsOf: parsed.pairwiseCiphers)
                wpaAKMSuites.append(contentsOf: parsed.akmSuites)
                groupCipher = parsed.groupCipher ?? groupCipher
                rawSuiteSelectors.append(contentsOf: parsed.rawSuiteSelectors)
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
            rsnAKMSuites: unique(rsnAKMSuites),
            wpaAKMSuites: unique(wpaAKMSuites),
            pairwiseCiphers: uniquePairwiseCiphers,
            rsnPairwiseCiphers: unique(rsnPairwiseCiphers),
            groupCipher: rsnGroupCipher ?? groupCipher,
            groupManagementCipher: groupManagementCipher,
            pmfCapable: pmfCapable,
            pmfRequired: pmfRequired
        )
        let shouldFallbackToCoreWLAN = shouldFallbackToCoreWLAN(
            hasSecurityInformationElement: hasWPA || hasRSN,
            malformed: malformed,
            coreWLANClassifications: coreWLANClassifications
        )
        let kind = if shouldFallbackToCoreWLAN {
            fallbackSecurityKind(from: coreWLANClassifications)
        } else {
            parsedKind
        }
        let warnings = warnings(
            malformed: malformed,
            rawSuiteSelectors: uniqueRawSuiteSelectors,
            kind: kind,
            akmSuites: uniqueAKMSuites,
            pmfRequired: pmfRequired,
            groupCipher: rsnGroupCipher ?? groupCipher,
            groupManagementCipher: groupManagementCipher
        )
        let sourcePriority: [SecurityDataSource] = if shouldFallbackToCoreWLAN {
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
            groupCipher: rsnGroupCipher ?? groupCipher,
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

        guard bytes[0] == 0x01, bytes[1] == 0x00 else {
            return ([], [], nil, nil, nil, nil, [], true)
        }

        var index = 2
        var pairwiseCiphers: [CipherSuite] = []
        var akmSuites: [AKMSuite] = []
        var rawSuiteSelectors: [RawSuiteSelector] = []

        let groupCipherSelector = ArraySlice(bytes[index..<index + 4])
        let groupCipher = cipherSuite(groupCipherSelector, role: .groupCipher)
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
            pairwiseCiphers.append(cipherSuite(selector, role: .pairwiseCipher))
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
        } else if index < bytes.count {
            return (akmSuites, pairwiseCiphers, groupCipher, nil, nil, nil, rawSuiteSelectors, true)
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
        } else if index < bytes.count {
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

        if index + 4 <= bytes.count {
            let selector = ArraySlice(bytes[index..<index + 4])
            groupManagementCipher = cipherSuite(selector, role: .groupManagementCipher)
            appendUnknownSelector(selector, role: .groupManagementCipher, to: &rawSuiteSelectors)
            index += 4
        }

        if index < bytes.count {
            return (
                akmSuites,
                pairwiseCiphers,
                groupCipher,
                groupManagementCipher,
                pmfCapable,
                pmfRequired,
                rawSuiteSelectors,
                true
            )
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

    private func parseWPA(_ body: Data.SubSequence) -> (
        akmSuites: [AKMSuite],
        pairwiseCiphers: [CipherSuite],
        groupCipher: CipherSuite?,
        rawSuiteSelectors: [RawSuiteSelector],
        malformed: Bool
    ) {
        let bytes = Array(body)
        guard bytes.count >= 12 else {
            return ([], [], nil, [], true)
        }

        guard bytes[4] == 0x01, bytes[5] == 0x00 else {
            return ([], [], nil, [], true)
        }

        var index = 6
        var pairwiseCiphers: [CipherSuite] = []
        var akmSuites: [AKMSuite] = []
        var rawSuiteSelectors: [RawSuiteSelector] = []

        let groupCipherSelector = ArraySlice(bytes[index..<index + 4])
        let groupCipher = wpaCipherSuite(groupCipherSelector)
        appendUnknownWPASelector(groupCipherSelector, role: .groupCipher, to: &rawSuiteSelectors)
        index += 4

        guard index + 2 <= bytes.count else {
            return (akmSuites, pairwiseCiphers, groupCipher, rawSuiteSelectors, true)
        }

        let pairwiseCount = Int(bytes[index]) | (Int(bytes[index + 1]) << 8)
        index += 2

        guard index + pairwiseCount * 4 <= bytes.count else {
            return (akmSuites, pairwiseCiphers, groupCipher, rawSuiteSelectors, true)
        }

        for _ in 0..<pairwiseCount {
            let selector = ArraySlice(bytes[index..<index + 4])
            pairwiseCiphers.append(wpaCipherSuite(selector))
            appendUnknownWPASelector(selector, role: .pairwiseCipher, to: &rawSuiteSelectors)
            index += 4
        }

        guard index + 2 <= bytes.count else {
            return (akmSuites, pairwiseCiphers, groupCipher, rawSuiteSelectors, true)
        }

        let akmCount = Int(bytes[index]) | (Int(bytes[index + 1]) << 8)
        index += 2

        guard index + akmCount * 4 <= bytes.count else {
            return (akmSuites, pairwiseCiphers, groupCipher, rawSuiteSelectors, true)
        }

        for _ in 0..<akmCount {
            let selector = ArraySlice(bytes[index..<index + 4])
            akmSuites.append(wpaAKMSuite(selector))
            appendUnknownWPASelector(selector, role: .akm, to: &rawSuiteSelectors)
            index += 4
        }

        guard index == bytes.count else {
            return (akmSuites, pairwiseCiphers, groupCipher, rawSuiteSelectors, true)
        }

        return (akmSuites, pairwiseCiphers, groupCipher, rawSuiteSelectors, false)
    }

    private func hasWPAOUIAndType(_ body: Data.SubSequence) -> Bool {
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
        case 1:
            return .enterprise
        case 3:
            return .ftEnterprise
        case 5:
            return .enterpriseSHA256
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

    private func cipherSuite(_ bytes: ArraySlice<UInt8>, role: SuiteSelectorRole) -> CipherSuite {
        guard bytes.count == 4, hasRSNOUI(bytes) else {
            return .unknown
        }

        switch role {
        case .groupCipher, .pairwiseCipher:
            switch bytes.last {
            case 2:
                return .tkip
            case 4:
                return .ccmp
            case 9:
                return .gcmp256
            default:
                return .unknown
            }
        case .groupManagementCipher:
            switch bytes.last {
            case 6:
                return .bipCmac128
            case 12:
                return .bipGmac256
            default:
                return .unknown
            }
        case .akm:
            return .unknown
        }
    }

    private func wpaAKMSuite(_ bytes: ArraySlice<UInt8>) -> AKMSuite {
        guard bytes.count == 4, hasWPAOUI(bytes) else {
            return .unknown
        }

        switch bytes.last {
        case 1:
            return .enterprise
        case 2:
            return .psk
        default:
            return .unknown
        }
    }

    private func wpaCipherSuite(_ bytes: ArraySlice<UInt8>) -> CipherSuite {
        guard bytes.count == 4, hasWPAOUI(bytes) else {
            return .unknown
        }

        switch bytes.last {
        case 2:
            return .tkip
        case 4:
            return .ccmp
        default:
            return .unknown
        }
    }

    private func securityKind(
        hasWPA: Bool,
        hasRSN: Bool,
        malformed: Bool,
        akmSuites: [AKMSuite],
        rsnAKMSuites: [AKMSuite],
        wpaAKMSuites: [AKMSuite],
        pairwiseCiphers: [CipherSuite],
        rsnPairwiseCiphers: [CipherSuite],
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
                return Set(wpaAKMSuites).contains(.enterprise) ? .wpaEnterprise : .wpaPersonal
            }

            let rsnKind = securityKind(
                hasWPA: false,
                hasRSN: true,
                malformed: false,
                akmSuites: rsnAKMSuites,
                rsnAKMSuites: rsnAKMSuites,
                wpaAKMSuites: [],
                pairwiseCiphers: rsnPairwiseCiphers,
                rsnPairwiseCiphers: rsnPairwiseCiphers,
                groupCipher: groupCipher,
                groupManagementCipher: groupManagementCipher,
                pmfCapable: pmfCapable,
                pmfRequired: pmfRequired
            )

            if rsnKind == .wpa2Personal {
                return .wpaWpa2Personal
            }

            if rsnKind == .wpa2Enterprise {
                return .wpaWpa2Enterprise
            }

            return rsnKind
        }

        guard hasRSN else {
            return .open
        }

        let suiteSet = Set(akmSuites)
        if suiteSet.contains(.owe), suiteSet.count > 1 {
            return .unsupportedOrUnrecognizedRSN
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

        if (suiteSet.contains(.enterprise) || suiteSet.contains(.ftEnterprise)),
           suiteSet.contains(.enterpriseSHA256),
           pmfCapable == true,
           pmfRequired == false {
            return .wpa2Wpa3Enterprise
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

        if suiteSet.contains(.enterpriseSHA256) {
            return pmfCapable == true && pmfRequired == true ? .wpa3Enterprise : .unsupportedOrUnrecognizedRSN
        }

        if suiteSet.contains(.enterprise) || suiteSet.contains(.ftEnterprise) {
            return .wpa2Enterprise
        }

        if suiteSet.contains(.owe) {
            return pmfCapable == true && pmfRequired == true ? .owe : .unsupportedOrUnrecognizedRSN
        }

        return .unknown
    }

    private func shouldFallbackToCoreWLAN(
        hasSecurityInformationElement: Bool,
        malformed: Bool,
        coreWLANClassifications: Set<CoreWlanSecurityClassification>
    ) -> Bool {
        guard !coreWLANClassifications.isEmpty else {
            return false
        }

        if malformed {
            return true
        }

        return !hasSecurityInformationElement
            && coreWLANClassifications.contains { classification in
                classification != .open && classification != .unknown
            }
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
            guard cipherSuite(selector, role: role) == .unknown else {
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

        if classifications.contains(.wpaEnterpriseMixed) {
            return .wpaWpa2Enterprise
        }

        if classifications.contains(.wpaPersonalMixed) {
            return .wpaWpa2Personal
        }

        if classifications.contains(.wpa2Enterprise) {
            return .wpa2Enterprise
        }

        if classifications.contains(.wpaEnterprise) {
            return .wpaEnterprise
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
        kind: SecurityKind,
        akmSuites: [AKMSuite],
        pmfRequired: Bool?,
        groupCipher: CipherSuite?,
        groupManagementCipher: CipherSuite?
    ) -> [SecurityWarning] {
        var warnings: [SecurityWarning] = []
        if malformed {
            warnings.append(.malformedInformationElement)
        }

        warnings.append(contentsOf: rawSuiteSelectors.map(SecurityWarning.unknownSuiteSelector))

        let suiteSet = Set(akmSuites)
        let hasPMFRequiredMissingCause = if suiteSet.contains(.sae), suiteSet.count == 1 {
            pmfRequired != true
        } else if suiteSet.contains(.owe), suiteSet.count == 1 {
            pmfRequired != true
        } else if suiteSet.contains(.enterpriseSHA256), suiteSet.isDisjoint(with: [.enterprise, .ftEnterprise]) {
            pmfRequired != true
        } else {
            false
        }

        if kind == .unsupportedOrUnrecognizedRSN,
           hasPMFRequiredMissingCause {
            warnings.append(.pmfRequiredMissing)
        }

        if kind == .unsupportedOrUnrecognizedRSN,
           suiteSet.contains(.suiteB192),
           groupCipher != nil || groupManagementCipher != nil {
            warnings.append(.incompleteEnterprise192Bit)
        }

        return unique(warnings)
    }

    private func hasRSNOUI(_ bytes: ArraySlice<UInt8>) -> Bool {
        bytes.count == 4
            && bytes[bytes.startIndex] == 0x00
            && bytes[bytes.index(bytes.startIndex, offsetBy: 1)] == 0x0f
            && bytes[bytes.index(bytes.startIndex, offsetBy: 2)] == 0xac
    }

    private func appendUnknownWPASelector(
        _ selector: ArraySlice<UInt8>,
        role: SuiteSelectorRole,
        to rawSuiteSelectors: inout [RawSuiteSelector]
    ) {
        guard selector.count == 4, selector.last != nil else {
            return
        }

        if role == .akm {
            guard wpaAKMSuite(selector) == .unknown else {
                return
            }
        } else {
            guard wpaCipherSuite(selector) == .unknown else {
                return
            }
        }

        rawSuiteSelectors.append(RawSuiteSelector(
            oui: Array(selector.prefix(3)),
            suiteType: selector[selector.index(selector.startIndex, offsetBy: 3)],
            role: role
        ))
    }

    private func hasWPAOUI(_ bytes: ArraySlice<UInt8>) -> Bool {
        bytes.count == 4
            && bytes[bytes.startIndex] == 0x00
            && bytes[bytes.index(bytes.startIndex, offsetBy: 1)] == 0x50
            && bytes[bytes.index(bytes.startIndex, offsetBy: 2)] == 0xf2
    }
}
