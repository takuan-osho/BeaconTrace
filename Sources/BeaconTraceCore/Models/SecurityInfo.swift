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
    public var displayName: String
    public var hasWPAInformationElement: Bool
    public var hasRSNInformationElement: Bool
    public var akmSuites: [AKMSuite]
    public var pairwiseCiphers: [CipherSuite]
    public var coreWLANDiagnostics: CoreWLANSecurityDiagnostics

    public init(
        displayName: String,
        hasWPAInformationElement: Bool,
        hasRSNInformationElement: Bool,
        akmSuites: [AKMSuite] = [],
        pairwiseCiphers: [CipherSuite] = [],
        coreWLANDiagnostics: CoreWLANSecurityDiagnostics = CoreWLANSecurityDiagnostics()
    ) {
        self.displayName = displayName
        self.hasWPAInformationElement = hasWPAInformationElement
        self.hasRSNInformationElement = hasRSNInformationElement
        self.akmSuites = akmSuites
        self.pairwiseCiphers = pairwiseCiphers
        self.coreWLANDiagnostics = coreWLANDiagnostics
    }

    public static let unknown = SecurityInfo(
        displayName: "Unknown",
        hasWPAInformationElement: false,
        hasRSNInformationElement: false
    )
}
