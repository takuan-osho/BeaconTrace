import Foundation

public enum AKMSuite: String, Equatable, Sendable {
    case psk = "PSK"
    case sae = "SAE"
    case owe = "OWE"
    case enterprise = "Enterprise"
    case unknown = "Unknown"
}

public enum CipherSuite: String, Equatable, Sendable {
    case ccmp = "CCMP"
    case tkip = "TKIP"
    case unknown = "Unknown"
}

public enum SecurityKind: Comparable, Hashable, Sendable {
    case open
    case owe
    case wpaPersonal
    case wpaWpa2Personal
    case wpa2Personal
    case wpa2Wpa3Personal
    case wpa3Personal
    case wpa2Enterprise
    case unknown
    case legacy(String)

    public init(displayName: String) {
        switch displayName {
        case "Open":
            self = .open
        case "OWE":
            self = .owe
        case "WPA-Personal":
            self = .wpaPersonal
        case "WPA/WPA2-Personal":
            self = .wpaWpa2Personal
        case "WPA2-Personal":
            self = .wpa2Personal
        case "WPA2/WPA3-Personal":
            self = .wpa2Wpa3Personal
        case "WPA3-Personal":
            self = .wpa3Personal
        case "WPA2-Enterprise":
            self = .wpa2Enterprise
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
        case .owe:
            "OWE"
        case .wpaPersonal:
            "WPA-Personal"
        case .wpaWpa2Personal:
            "WPA/WPA2-Personal"
        case .wpa2Personal:
            "WPA2-Personal"
        case .wpa2Wpa3Personal:
            "WPA2/WPA3-Personal"
        case .wpa3Personal:
            "WPA3-Personal"
        case .wpa2Enterprise:
            "WPA2-Enterprise"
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
        case .owe:
            1
        case .wpaPersonal:
            2
        case .wpaWpa2Personal:
            3
        case .wpa2Personal:
            4
        case .wpa2Wpa3Personal:
            5
        case .wpa3Personal:
            6
        case .wpa2Enterprise:
            7
        case .unknown:
            8
        case .legacy:
            9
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
    public var coreWLANDiagnostics: CoreWLANSecurityDiagnostics

    public var displayName: String {
        kind.displayName
    }

    public init(
        kind: SecurityKind,
        hasWPAInformationElement: Bool,
        hasRSNInformationElement: Bool,
        akmSuites: [AKMSuite] = [],
        pairwiseCiphers: [CipherSuite] = [],
        coreWLANDiagnostics: CoreWLANSecurityDiagnostics = CoreWLANSecurityDiagnostics()
    ) {
        self.kind = kind
        self.hasWPAInformationElement = hasWPAInformationElement
        self.hasRSNInformationElement = hasRSNInformationElement
        self.akmSuites = akmSuites
        self.pairwiseCiphers = pairwiseCiphers
        self.coreWLANDiagnostics = coreWLANDiagnostics
    }

    public init(
        displayName: String,
        hasWPAInformationElement: Bool,
        hasRSNInformationElement: Bool,
        akmSuites: [AKMSuite] = [],
        pairwiseCiphers: [CipherSuite] = [],
        coreWLANDiagnostics: CoreWLANSecurityDiagnostics = CoreWLANSecurityDiagnostics()
    ) {
        self.init(
            kind: SecurityKind(displayName: displayName),
            hasWPAInformationElement: hasWPAInformationElement,
            hasRSNInformationElement: hasRSNInformationElement,
            akmSuites: akmSuites,
            pairwiseCiphers: pairwiseCiphers,
            coreWLANDiagnostics: coreWLANDiagnostics
        )
    }

    public static let unknown = SecurityInfo(
        kind: .unknown,
        hasWPAInformationElement: false,
        hasRSNInformationElement: false
    )
}
