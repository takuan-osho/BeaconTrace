import Foundation

public enum AKMSuite: String, Equatable, Hashable, Sendable {
    case psk = "PSK"
    case sae = "SAE"
    case saeExtKey = "SAE-EXT-KEY"
    case ftSaeExtKey = "FT-SAE-EXT-KEY"
    case owe = "OWE"
    case enterprise = "802.1X"
    case ftEnterprise = "FT-802.1X"
    case enterpriseSHA256 = "802.1X-SHA256"
    case suiteB192 = "Suite-B-192"
    case unknown = "Unknown"
}

public enum CipherSuite: String, Equatable, Hashable, Sendable {
    case ccmp = "CCMP-128"
    case tkip = "TKIP"
    case bipCmac128 = "BIP-CMAC-128"
    case gcmp256 = "GCMP-256"
    case bipGmac256 = "BIP-GMAC-256"
    case unknown = "Unknown"
}

public enum SuiteSelectorRole: String, Equatable, Hashable, Sendable {
    case groupCipher
    case pairwiseCipher
    case akm
    case groupManagementCipher
}

public struct RawSuiteSelector: Equatable, Hashable, Sendable {
    public var oui: [UInt8]
    public var suiteType: UInt8
    public var role: SuiteSelectorRole

    public init(oui: [UInt8], suiteType: UInt8, role: SuiteSelectorRole) {
        self.oui = oui
        self.suiteType = suiteType
        self.role = role
    }

    public var displayValue: String {
        let ouiText = oui.map { value in
            let hex = String(value, radix: 16, uppercase: true)
            return hex.count == 1 ? "0\(hex)" : hex
        }
        .joined(separator: "-")
        return "\(ouiText):\(suiteType)"
    }
}

public enum SecurityWarning: Equatable, Hashable, Sendable {
    case malformedInformationElement
    case pmfRequiredMissing
    case unknownSuiteSelector(RawSuiteSelector)
    case incompleteEnterprise192Bit
}

public enum SecurityDataSource: Equatable, Hashable, Sendable {
    case coreWLANInformationElements
    case coreWLAN
    case derived
}

public enum SecurityBadge: Equatable, Hashable, Sendable {
    case insecure
    case legacy
    case legacyWeak
    case standard
    case compatibilityMode
    case strong
    case highSecurity
    case encryptedNotAuthenticated
    case unknown
}

public enum SecurityPMFStatus: Equatable, Hashable, Sendable {
    case required
    case capableNotRequired
    case capable
    case notCapable
    case unknown
}

public enum SecurityDetailEvidence: Equatable, Hashable, Sendable {
    case transitionMode
    case akmSuites([AKMSuite])
    case pairwiseCiphers([CipherSuite])
    case groupCipher(CipherSuite)
    case groupManagementCipher(CipherSuite)
    case pmf(SecurityPMFStatus)
    case unauthenticatedEncryption
    case passwordNotRequired
    case source(SecurityDataSource)
    case coreWLANClassifications([CoreWlanSecurityClassification])
    case rawSuiteSelector(RawSuiteSelector)
    case warning(SecurityWarning)
}

public enum CoreWlanSecurityClassification: Comparable, Hashable, Sendable {
    case open
    case wep
    case wpaPersonal
    case wpaPersonalMixed
    case wpa2Personal
    case wpaEnterprise
    case wpaEnterpriseMixed
    case wpa2Enterprise
    case wpa3Personal
    case wpa3Enterprise
    case wpa3Transition
    case owe
    case oweTransition
    case unknown
    case unknownRaw(Int)

    public var displayName: String {
        switch self {
        case .open:
            "Open"
        case .wep:
            "WEP"
        case .wpaPersonal:
            "WPA Personal"
        case .wpaPersonalMixed:
            "WPA Personal Mixed"
        case .wpa2Personal:
            "WPA2 Personal"
        case .wpaEnterprise:
            "WPA Enterprise"
        case .wpaEnterpriseMixed:
            "WPA Enterprise Mixed"
        case .wpa2Enterprise:
            "WPA2 Enterprise"
        case .wpa3Personal:
            "WPA3 Personal"
        case .wpa3Enterprise:
            "WPA3 Enterprise"
        case .wpa3Transition:
            "WPA3 Transition"
        case .owe:
            "OWE"
        case .oweTransition:
            "OWE Transition"
        case .unknown:
            "Unknown"
        case let .unknownRaw(rawValue):
            "Unknown CoreWLAN \(rawValue)"
        }
    }
}

public enum SecurityKind: Comparable, Hashable, Sendable {
    case open
    case insecureLegacySecurity
    case owe
    case wpaPersonal
    case wpaEnterprise
    case wpaWpa2Personal
    case wpaWpa2Enterprise
    case wpa2Personal
    case wpa2Wpa3Personal
    case wpa3Personal
    case wpa2Enterprise
    case wpa2Wpa3Enterprise
    case wpa3Enterprise
    case wpa3Enterprise192Bit
    case enhancedOpenTransition
    case unsupportedOrUnrecognizedRSN
    case unknown
    case legacy(String)

    public init(displayName: String) {
        switch displayName {
        case "Open":
            self = .open
        case "OWE":
            self = .owe
        case "Insecure legacy security":
            self = .insecureLegacySecurity
        case "Enhanced Open":
            self = .owe
        case "WPA-Personal":
            self = .wpaPersonal
        case "WPA-Enterprise":
            self = .wpaEnterprise
        case "WPA/WPA2-Personal":
            self = .wpaWpa2Personal
        case "WPA/WPA2-Enterprise":
            self = .wpaWpa2Enterprise
        case "WPA2-Personal":
            self = .wpa2Personal
        case "WPA2/WPA3-Personal":
            self = .wpa2Wpa3Personal
        case "WPA3-Personal":
            self = .wpa3Personal
        case "WPA2-Enterprise":
            self = .wpa2Enterprise
        case "WPA2/WPA3-Enterprise":
            self = .wpa2Wpa3Enterprise
        case "WPA3-Enterprise":
            self = .wpa3Enterprise
        case "WPA3-Enterprise 192-bit":
            self = .wpa3Enterprise192Bit
        case "Enhanced Open Transition":
            self = .enhancedOpenTransition
        case "Unsupported or unrecognized RSN":
            self = .unsupportedOrUnrecognizedRSN
        case "Unknown":
            self = .unknown
        default:
            self = .legacy(displayName)
        }
    }

    public var displayName: String {
        switch self {
        case .open:
            "Open"
        case .insecureLegacySecurity:
            "Insecure legacy security"
        case .owe:
            "Enhanced Open"
        case .wpaPersonal:
            "WPA-Personal"
        case .wpaEnterprise:
            "WPA-Enterprise"
        case .wpaWpa2Personal:
            "WPA/WPA2-Personal"
        case .wpaWpa2Enterprise:
            "WPA/WPA2-Enterprise"
        case .wpa2Personal:
            "WPA2-Personal"
        case .wpa2Wpa3Personal:
            "WPA2/WPA3-Personal"
        case .wpa3Personal:
            "WPA3-Personal"
        case .wpa2Enterprise:
            "WPA2-Enterprise"
        case .wpa2Wpa3Enterprise:
            "WPA2/WPA3-Enterprise"
        case .wpa3Enterprise:
            "WPA3-Enterprise"
        case .wpa3Enterprise192Bit:
            "WPA3-Enterprise 192-bit"
        case .enhancedOpenTransition:
            "Enhanced Open Transition"
        case .unsupportedOrUnrecognizedRSN:
            "Unsupported or unrecognized RSN"
        case .unknown:
            "Unknown"
        case let .legacy(displayName):
            displayName
        }
    }

    public var sortRank: Int {
        switch self {
        case .open:
            0
        case .insecureLegacySecurity:
            1
        case .owe:
            2
        case .wpaPersonal:
            3
        case .wpaEnterprise:
            4
        case .wpaWpa2Personal:
            5
        case .wpaWpa2Enterprise:
            6
        case .wpa2Personal:
            7
        case .wpa2Wpa3Personal:
            8
        case .wpa3Personal:
            9
        case .wpa2Enterprise:
            10
        case .wpa2Wpa3Enterprise:
            11
        case .wpa3Enterprise:
            12
        case .wpa3Enterprise192Bit:
            13
        case .enhancedOpenTransition:
            14
        case .unsupportedOrUnrecognizedRSN:
            15
        case .unknown:
            16
        case .legacy:
            17
        }
    }

    public var displaySortValue: String {
        "\(sortRank)-\(displayName)"
    }

    public static func areInSortOrder(_ lhs: SecurityKind, _ rhs: SecurityKind) -> Bool {
        lhs < rhs
    }

    public static func < (lhs: SecurityKind, rhs: SecurityKind) -> Bool {
        if lhs.sortRank != rhs.sortRank {
            return lhs.sortRank < rhs.sortRank
        }

        let localizedOrder = lhs.displayName.localizedStandardCompare(rhs.displayName)
        if localizedOrder != .orderedSame {
            return localizedOrder == .orderedAscending
        }

        return lhs.displayName < rhs.displayName
    }
}

public struct CoreWLANSecurityDiagnostics: Equatable, Sendable {
    public var supportsWEP: Bool
    public var supportsWPA: Bool
    public var supportsWPA2: Bool
    public var supportsWPA3: Bool

    public init(supportsWEP: Bool = false, supportsWPA: Bool = false, supportsWPA2: Bool = false, supportsWPA3: Bool = false) {
        self.supportsWEP = supportsWEP
        self.supportsWPA = supportsWPA
        self.supportsWPA2 = supportsWPA2
        self.supportsWPA3 = supportsWPA3
    }
}

public struct SecurityInfo: Equatable, Sendable {
    public var kind: SecurityKind
    public var hasWPAInformationElement: Bool
    public var hasRSNInformationElement: Bool
    public var akmSuites: [AKMSuite]
    public var pairwiseCiphers: [CipherSuite]
    public var groupCipher: CipherSuite?
    public var groupManagementCipher: CipherSuite?
    public var pmfCapable: Bool?
    public var pmfRequired: Bool?
    public var isTransitionMode: Bool
    public var rawSuiteSelectors: [RawSuiteSelector]
    public var warnings: [SecurityWarning]
    public var coreWlanClassifications: Set<CoreWlanSecurityClassification>
    public var sourcePriority: [SecurityDataSource]
    public var coreWLANDiagnostics: CoreWLANSecurityDiagnostics

    public var displayName: String {
        kind.displayName
    }

    public var displaySource: SecurityDataSource {
        if sourcePriority.contains(.coreWLAN) {
            return .coreWLAN
        }

        if sourcePriority.contains(.coreWLANInformationElements) {
            return .coreWLANInformationElements
        }

        return .derived
    }

    public var detailLines: [String] {
        detailEvidence.map(\.englishDescription)
    }

    public var detailEvidence: [SecurityDetailEvidence] {
        var evidence: [SecurityDetailEvidence] = []

        if isTransitionMode {
            evidence.append(.transitionMode)
        }

        if !akmSuites.isEmpty {
            evidence.append(.akmSuites(akmSuites))
        }

        if !pairwiseCiphers.isEmpty {
            evidence.append(.pairwiseCiphers(pairwiseCiphers))
        }

        if let groupCipher {
            evidence.append(.groupCipher(groupCipher))
        }

        if let groupManagementCipher {
            evidence.append(.groupManagementCipher(groupManagementCipher))
        }

        if let pmfStatus {
            evidence.append(.pmf(pmfStatus))
        }

        if kind == .owe {
            evidence.append(.unauthenticatedEncryption)
            evidence.append(.passwordNotRequired)
        }

        if let source {
            evidence.append(.source(source))
        }

        if !coreWlanClassifications.isEmpty {
            evidence.append(.coreWLANClassifications(coreWlanClassifications.sorted()))
        }

        evidence.append(contentsOf: rawSuiteSelectors.map(SecurityDetailEvidence.rawSuiteSelector))
        evidence.append(contentsOf: warnings.map(SecurityDetailEvidence.warning))

        return evidence
    }

    public init(
        kind: SecurityKind,
        hasWPAInformationElement: Bool,
        hasRSNInformationElement: Bool,
        akmSuites: [AKMSuite] = [],
        pairwiseCiphers: [CipherSuite] = [],
        groupCipher: CipherSuite? = nil,
        groupManagementCipher: CipherSuite? = nil,
        pmfCapable: Bool? = nil,
        pmfRequired: Bool? = nil,
        isTransitionMode: Bool = false,
        rawSuiteSelectors: [RawSuiteSelector] = [],
        warnings: [SecurityWarning] = [],
        coreWlanClassifications: Set<CoreWlanSecurityClassification> = [],
        sourcePriority: [SecurityDataSource] = [.derived],
        coreWLANDiagnostics: CoreWLANSecurityDiagnostics = CoreWLANSecurityDiagnostics()
    ) {
        self.kind = kind
        self.hasWPAInformationElement = hasWPAInformationElement
        self.hasRSNInformationElement = hasRSNInformationElement
        self.akmSuites = akmSuites
        self.pairwiseCiphers = pairwiseCiphers
        self.groupCipher = groupCipher
        self.groupManagementCipher = groupManagementCipher
        self.pmfCapable = pmfCapable
        self.pmfRequired = pmfRequired
        self.isTransitionMode = isTransitionMode
        self.rawSuiteSelectors = rawSuiteSelectors
        self.warnings = warnings
        self.coreWlanClassifications = coreWlanClassifications
        self.sourcePriority = sourcePriority
        self.coreWLANDiagnostics = coreWLANDiagnostics
    }

    public init(
        displayName: String,
        hasWPAInformationElement: Bool,
        hasRSNInformationElement: Bool,
        akmSuites: [AKMSuite] = [],
        pairwiseCiphers: [CipherSuite] = [],
        groupCipher: CipherSuite? = nil,
        groupManagementCipher: CipherSuite? = nil,
        pmfCapable: Bool? = nil,
        pmfRequired: Bool? = nil,
        isTransitionMode: Bool = false,
        rawSuiteSelectors: [RawSuiteSelector] = [],
        warnings: [SecurityWarning] = [],
        coreWlanClassifications: Set<CoreWlanSecurityClassification> = [],
        sourcePriority: [SecurityDataSource] = [.derived],
        coreWLANDiagnostics: CoreWLANSecurityDiagnostics = CoreWLANSecurityDiagnostics()
    ) {
        self.init(
            kind: SecurityKind(displayName: displayName),
            hasWPAInformationElement: hasWPAInformationElement,
            hasRSNInformationElement: hasRSNInformationElement,
            akmSuites: akmSuites,
            pairwiseCiphers: pairwiseCiphers,
            groupCipher: groupCipher,
            groupManagementCipher: groupManagementCipher,
            pmfCapable: pmfCapable,
            pmfRequired: pmfRequired,
            isTransitionMode: isTransitionMode,
            rawSuiteSelectors: rawSuiteSelectors,
            warnings: warnings,
            coreWlanClassifications: coreWlanClassifications,
            sourcePriority: sourcePriority,
            coreWLANDiagnostics: coreWLANDiagnostics
        )
    }

    public static let unknown = SecurityInfo(
        kind: .unknown,
        hasWPAInformationElement: false,
        hasRSNInformationElement: false
    )

    private var pmfDescription: String? {
        pmfStatus?.englishDescription
    }

    private var pmfStatus: SecurityPMFStatus? {
        switch (pmfCapable, pmfRequired) {
        case (_, true):
            .required
        case (true, false):
            .capableNotRequired
        case (true, nil):
            .capable
        case (false, false):
            .notCapable
        case (nil, nil):
            nil
        default:
            .unknown
        }
    }

    private var sourceDescription: String? {
        source?.englishDescription
    }

    private var source: SecurityDataSource? {
        displaySource == .derived ? nil : displaySource
    }
}

extension SecurityPMFStatus {
    fileprivate var englishDescription: String {
        switch self {
        case .required:
            "Required"
        case .capableNotRequired:
            "Capable, not required"
        case .capable:
            "Capable"
        case .notCapable:
            "Not capable"
        case .unknown:
            "Unknown"
        }
    }
}

extension SecurityDataSource {
    fileprivate var englishDescription: String {
        switch self {
        case .coreWLAN:
            "CoreWLAN fallback"
        case .coreWLANInformationElements:
            "CoreWLAN information elements"
        case .derived:
            "Derived"
        }
    }
}

extension SecurityDetailEvidence {
    fileprivate var englishDescription: String {
        switch self {
        case .transitionMode:
            "Mode: Transition"
        case let .akmSuites(suites):
            "AKM: \(suites.map(\.rawValue).joined(separator: ", "))"
        case let .pairwiseCiphers(ciphers):
            "Pairwise: \(ciphers.map(\.rawValue).joined(separator: ", "))"
        case let .groupCipher(cipher):
            "Group cipher: \(cipher.rawValue)"
        case let .groupManagementCipher(cipher):
            "Group management: \(cipher.rawValue)"
        case let .pmf(status):
            "PMF: \(status.englishDescription)"
        case .unauthenticatedEncryption:
            "Authentication: Unauthenticated encryption"
        case .passwordNotRequired:
            "Password: Not required"
        case let .source(source):
            "Source: \(source.englishDescription)"
        case let .coreWLANClassifications(classifications):
            "macOS: \(classifications.map(\.displayName).joined(separator: ", "))"
        case let .rawSuiteSelector(selector):
            "Raw selector: \(selector.displayValue)"
        case let .warning(warning):
            "Warning: \(warning.englishDescription)"
        }
    }
}

extension SecurityWarning {
    fileprivate var englishDescription: String {
        switch self {
        case .malformedInformationElement:
            "Malformed information element"
        case .pmfRequiredMissing:
            "PMF required is missing"
        case let .unknownSuiteSelector(selector):
            "Unknown suite selector \(selector.displayValue)"
        case .incompleteEnterprise192Bit:
            "Incomplete WPA3 Enterprise 192-bit suite"
        }
    }
}
