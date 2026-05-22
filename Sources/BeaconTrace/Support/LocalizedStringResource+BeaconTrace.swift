import BeaconTraceCore
import Foundation

extension LocalizedStringResource {
    static let appName = beaconTrace("appName", defaultValue: "BeaconTrace")
    static let all = beaconTrace("all", defaultValue: "All")
    static let allowLocation = beaconTrace("allowLocation", defaultValue: "Allow Location")
    static let analysis = beaconTrace("analysis", defaultValue: "Analysis")
    static let autoScan = beaconTrace("autoScan", defaultValue: "Auto Scan")
    static let band = beaconTrace("band", defaultValue: "Band")
    static let bands = beaconTrace("bands", defaultValue: "Bands")
    static let bssid = beaconTrace("bssid", defaultValue: "BSSID")
    static let channel = beaconTrace("channel", defaultValue: "Channel")
    static let channelBandAccessibilityPrefix = beaconTrace(
        "channelBandAccessibilityPrefix",
        defaultValue: "Channel band"
    )
    static let channelFootprint = beaconTrace("channelFootprint", defaultValue: "Channel Footprint")
    static let channelFootprintNote = beaconTrace(
        "channelFootprintNote",
        defaultValue: "Advertised channel footprint, not a live spectrum view."
    )
    static let channelOccupancy = beaconTrace("channelOccupancy", defaultValue: "Channel Footprint")
    static let connected = beaconTrace("connected", defaultValue: "Connected")
    static let defaultAutoScanEnabled = beaconTrace(
        "defaultAutoScanEnabled",
        defaultValue: "Enable Auto Scan at launch"
    )
    static let defaultAutoScanEnabledDescription = beaconTrace(
        "defaultAutoScanEnabledDescription",
        defaultValue: "When this is on, BeaconTrace starts scanning automatically after Location permission has already been granted."
    )
    static let exportCSV = beaconTrace("exportCSV", defaultValue: "Export CSV")
    static let general = beaconTrace("general", defaultValue: "General")
    static let language = beaconTrace("language", defaultValue: "Language")
    static let languageFollowsSystem = beaconTrace(
        "languageFollowsSystem",
        defaultValue: "BeaconTrace follows the language selected in macOS System Settings."
    )
    static let lastScan = beaconTrace("lastScan", defaultValue: "Last Scan")
    static let locationAuthorized = beaconTrace("locationAuthorized", defaultValue: "Authorized")
    static let locationDenied = beaconTrace("locationDenied", defaultValue: "Denied")
    static let locationNotDetermined = beaconTrace("locationNotDetermined", defaultValue: "Not Determined")
    static let locationRestricted = beaconTrace("locationRestricted", defaultValue: "Restricted")
    static let locationUnknown = beaconTrace("locationUnknown", defaultValue: "Unknown")
    static let networkHidden = beaconTrace("networkHidden", defaultValue: "(hidden)")
    static let matchChartBandToSidebar = beaconTrace(
        "matchChartBandToSidebar",
        defaultValue: "Match chart band to sidebar Band filter"
    )
    static let networks = beaconTrace("networks", defaultValue: "Networks")
    static let noScanYet = beaconTrace("noScanYet", defaultValue: "No scan yet")
    static let notSelected = beaconTrace("notSelected", defaultValue: "Not selected")
    static let notConnected = beaconTrace("notConnected", defaultValue: "Not connected")
    static let notAvailable = beaconTrace("notAvailable", defaultValue: "N/A")
    static let permissionRequired = beaconTrace("permissionRequired", defaultValue: "Permission required")
    static let privacy = beaconTrace("privacy", defaultValue: "Privacy")
    static let privacyMode = beaconTrace("privacyMode", defaultValue: "Privacy Mode")
    static let privacyModeDescription = beaconTrace(
        "privacyModeDescription",
        defaultValue: "Hide network identifiers while sharing screenshots or recordings."
    )
    static let privacyModeOn = beaconTrace("privacyModeOn", defaultValue: "Privacy Mode On")
    static let privacySearchDisabledDescription = beaconTrace(
        "privacySearchDisabledDescription",
        defaultValue: "Search is unavailable while Privacy Mode hides network identifiers."
    )
    static let privacySSIDRedactedDescription = beaconTrace(
        "privacySSIDRedactedDescription",
        defaultValue: "SSID redacted by Privacy Mode."
    )
    static let privacyBSSIDRedactedDescription = beaconTrace(
        "privacyBSSIDRedactedDescription",
        defaultValue: "BSSID hidden by Privacy Mode."
    )
    static let protectedIdentifier = beaconTrace("protectedIdentifier", defaultValue: "Protected")
    static let ready = beaconTrace("ready", defaultValue: "Ready")
    static let rssi = beaconTrace("rssi", defaultValue: "RSSI")
    static let scan = beaconTrace("scan", defaultValue: "Scan")
    static let scanErrorUnexpected = beaconTrace(
        "scanErrorUnexpected",
        defaultValue: "Scan failed. Check Wi-Fi and Location settings, then try again."
    )
    static let scanning = beaconTrace("scanning", defaultValue: "Scanning")
    static let scanningForNetworks = beaconTrace("scanningForNetworks", defaultValue: "Scanning for networks...")
    static let scanningSettings = beaconTrace("scanningSettings", defaultValue: "Scanning")
    static let security = beaconTrace("security", defaultValue: "Security")
    static let selected = beaconTrace("selected", defaultValue: "Selected")
    static let signal = beaconTrace("signal", defaultValue: "Signal")
    static let signalQuality = beaconTrace("signalQuality", defaultValue: "Signal quality")
    static let ssid = beaconTrace("ssid", defaultValue: "SSID")
    static let ssidOrBSSID = beaconTrace("ssidOrBSSID", defaultValue: "SSID or BSSID")
    static let status = beaconTrace("status", defaultValue: "Status")
    static let strongestRSSI = beaconTrace("strongestRSSI", defaultValue: "Strongest RSSI")
    static let strongestSignals = beaconTrace("strongestSignals", defaultValue: "Strongest Signals")
    static let syncAllPreservesManualBand = beaconTrace(
        "syncAllPreservesManualBand",
        defaultValue: "When the sidebar is set to All, the chart keeps its manual band selection."
    )
    static let width = beaconTrace("width", defaultValue: "Width")
    static let widthUnknown = beaconTrace("widthUnknown", defaultValue: "Unknown")

    static func beaconTrace(
        _ key: StaticString,
        defaultValue: String.LocalizationValue
    ) -> LocalizedStringResource {
        LocalizedStringResource(key, defaultValue: defaultValue, bundle: .atURL(BeaconTraceResources.bundle.bundleURL))
    }
}

enum L10n {
    static func string(_ resource: LocalizedStringResource) -> String {
        String(localized: resource)
    }

    static func locationStatus(_ status: String) -> String {
        string(.beaconTrace("locationStatusFormat", defaultValue: "Location: \(status)"))
    }

    static func toolbarInterval(seconds: String) -> String {
        string(.beaconTrace("toolbarIntervalFormat", defaultValue: "Every \(seconds)s"))
    }

    static func settingsInterval(seconds: String) -> String {
        string(.beaconTrace("settingsIntervalFormat", defaultValue: "Scan every \(seconds) seconds"))
    }

    static func noBandNetworks(_ band: WiFiBand) -> String {
        let bandText = bandDisplayName(band)
        return string(.beaconTrace("noBandNetworksFormat", defaultValue: "No \(bandText) networks are visible."))
    }

    static func bandDisplayName(_ band: WiFiBand) -> String {
        switch band {
        case .twoPointFourGHz, .fiveGHz, .sixGHz:
            band.rawValue
        case .unknown:
            string(.beaconTrace("bandUnknown", defaultValue: "Unknown"))
        }
    }

    static func networkDisplayName(_ displayName: String, isPlaceholder: Bool = false) -> String {
        isPlaceholder ? string(.networkHidden) : displayName
    }

    static func privacyNetworkAccessibilityLabel(_ displayName: String, isPlaceholder: Bool = false) -> String {
        let localizedDisplayName = networkDisplayName(displayName, isPlaceholder: isPlaceholder)
        return string(.beaconTrace(
            "privacyNetworkAccessibilityLabelFormat",
            defaultValue: "SSID redacted, \(localizedDisplayName)"
        ))
    }

    static func networkAlias(_ index: Int) -> String {
        let indexText = index < 10 ? "0\(index)" : index.formatted(.number)
        return string(.beaconTrace("networkAliasFormat", defaultValue: "Network \(indexText)"))
    }

    static func bssidDisplayName(_ displayName: String) -> String {
        displayName == "(unavailable)"
            ? string(.beaconTrace("bssidUnavailable", defaultValue: "(unavailable)"))
            : displayName
    }

    static func privacyBSSIDAccessibilityValue(_ displayName: String) -> String {
        let localizedDisplayName = bssidDisplayName(displayName)
        return string(.beaconTrace(
            "privacyBSSIDAccessibilityValueFormat",
            defaultValue: "\(localizedDisplayName). BSSID hidden by Privacy Mode."
        ))
    }

    static func widthDescription(widthMHz: Int?) -> String {
        widthMHz.map { "\($0) MHz" } ?? string(.widthUnknown)
    }

    static func securityDisplayName(_ kind: SecurityKind) -> String {
        switch kind {
        case .open:
            string(.beaconTrace("securityOpen", defaultValue: "Open"))
        case .insecureLegacySecurity:
            string(.beaconTrace("securityInsecureLegacy", defaultValue: "Insecure legacy security"))
        case .wpaPersonal:
            string(.beaconTrace("securityWpaPersonal", defaultValue: "WPA-Personal"))
        case .wpaEnterprise:
            string(.beaconTrace("securityWpaEnterprise", defaultValue: "WPA-Enterprise"))
        case .wpaWpa2Personal:
            string(.beaconTrace("securityWpaWpa2Personal", defaultValue: "WPA/WPA2-Personal"))
        case .wpaWpa2Enterprise:
            string(.beaconTrace("securityWpaWpa2Enterprise", defaultValue: "WPA/WPA2-Enterprise"))
        case .wpa2Personal:
            string(.beaconTrace("securityWpa2Personal", defaultValue: "WPA2-Personal"))
        case .wpa3Personal:
            string(.beaconTrace("securityWpa3Personal", defaultValue: "WPA3-Personal"))
        case .wpa2Wpa3Personal:
            string(.beaconTrace("securityWpa2Wpa3Personal", defaultValue: "WPA2/WPA3-Personal"))
        case .wpa2Enterprise:
            string(.beaconTrace("securityWpa2Enterprise", defaultValue: "WPA2-Enterprise"))
        case .wpa2Wpa3Enterprise:
            string(.beaconTrace("securityWpa2Wpa3Enterprise", defaultValue: "WPA2/WPA3-Enterprise"))
        case .wpa3Enterprise:
            string(.beaconTrace("securityWpa3Enterprise", defaultValue: "WPA3-Enterprise"))
        case .wpa3Enterprise192Bit:
            string(.beaconTrace("securityWpa3Enterprise192Bit", defaultValue: "WPA3-Enterprise 192-bit"))
        case .enhancedOpenTransition:
            string(.beaconTrace("securityEnhancedOpenTransition", defaultValue: "Enhanced Open Transition"))
        case .unsupportedOrUnrecognizedRSN:
            string(.beaconTrace("securityUnsupportedRSN", defaultValue: "Unsupported or unrecognized RSN"))
        case .owe:
            string(.beaconTrace("securityOwe", defaultValue: "Enhanced Open"))
        case .unknown:
            string(.beaconTrace("securityUnknown", defaultValue: "Unknown Security"))
        case let .legacy(displayName):
            displayName
        }
    }

    static func securityBadgeDisplayName(_ badge: SecurityBadge) -> String {
        switch badge {
        case .insecure:
            string(.beaconTrace("securityBadgeInsecure", defaultValue: "Insecure"))
        case .legacy:
            string(.beaconTrace("securityBadgeLegacy", defaultValue: "Legacy"))
        case .legacyWeak:
            string(.beaconTrace("securityBadgeLegacyWeak", defaultValue: "Legacy / weak"))
        case .standard:
            string(.beaconTrace("securityBadgeStandard", defaultValue: "Standard"))
        case .compatibilityMode:
            string(.beaconTrace("securityBadgeCompatibilityMode", defaultValue: "Compatibility mode"))
        case .strong:
            string(.beaconTrace("securityBadgeStrong", defaultValue: "Strong"))
        case .highSecurity:
            string(.beaconTrace("securityBadgeHighSecurity", defaultValue: "High security"))
        case .encryptedNotAuthenticated:
            string(.beaconTrace(
                "securityBadgeEncryptedNotAuthenticated",
                defaultValue: "Encrypted, not authenticated"
            ))
        case .unknown:
            string(.beaconTrace("securityBadgeUnknown", defaultValue: "Unknown"))
        }
    }

    static func securitySourceBadgeDisplayName(_ source: SecurityDataSource) -> String {
        switch source {
        case .coreWLANInformationElements:
            string(.beaconTrace("securitySourceBadgeBeacon", defaultValue: "Beacon"))
        case .coreWLAN:
            string(.beaconTrace("securitySourceBadgeMacOS", defaultValue: "macOS"))
        case .derived:
            string(.beaconTrace("securitySourceBadgeDerived", defaultValue: "Derived"))
        }
    }

    static func securityDetailAccessibilityText(_ evidence: [SecurityDetailEvidence]) -> String {
        evidence.map(securityDetailLine).joined(separator: "\n")
    }

    static func securityTableDetailAccessibilityText(_ evidence: [SecurityDetailEvidence]) -> String {
        let lines = evidence.compactMap(securityTableDetailLine)
        var seenLines: Set<String> = []
        return lines.filter { line in
            seenLines.insert(line).inserted
        }.joined(separator: "\n")
    }

    static func securityAccessibilityValue(badge: SecurityBadge, warnings: [SecurityWarning]) -> String {
        let badgeName = securityBadgeDisplayName(badge)
        let criticalWarnings = warnings.filter { warning in
            switch warning {
            case .malformedInformationElement, .pmfRequiredMissing, .incompleteEnterprise192Bit:
                true
            case .unknownSuiteSelector:
                false
            }
        }

        guard !criticalWarnings.isEmpty else {
            return badgeName
        }

        let warningText = criticalWarnings
            .map(securityWarningDisplayName)
            .joined(separator: ", ")
        return string(.beaconTrace("securityAccessibilityValueWithWarningsFormat", defaultValue: "\(badgeName), warning: \(warningText)"))
    }

    private static func securityDetailLine(_ evidence: SecurityDetailEvidence) -> String {
        switch evidence {
        case .transitionMode:
            string(.beaconTrace("securityDetailTransitionMode", defaultValue: "Mode: Transition"))
        case let .akmSuites(suites):
            string(.beaconTrace(
                "securityDetailAKMFormat",
                defaultValue: "AKM: \(suites.map(\.rawValue).joined(separator: ", "))"
            ))
        case let .pairwiseCiphers(ciphers):
            string(.beaconTrace(
                "securityDetailPairwiseFormat",
                defaultValue: "Pairwise: \(ciphers.map(\.rawValue).joined(separator: ", "))"
            ))
        case let .groupCipher(cipher):
            string(.beaconTrace("securityDetailGroupCipherFormat", defaultValue: "Group cipher: \(cipher.rawValue)"))
        case let .groupManagementCipher(cipher):
            string(.beaconTrace(
                "securityDetailGroupManagementFormat",
                defaultValue: "Group management: \(cipher.rawValue)"
            ))
        case let .pmf(status):
            string(.beaconTrace("securityDetailPMFFormat", defaultValue: "PMF: \(pmfStatusDisplayName(status))"))
        case .unauthenticatedEncryption:
            string(.beaconTrace(
                "securityDetailUnauthenticatedEncryption",
                defaultValue: "Authentication: Unauthenticated encryption"
            ))
        case .passwordNotRequired:
            string(.beaconTrace("securityDetailPasswordNotRequired", defaultValue: "Password: Not required"))
        case let .source(source):
            string(.beaconTrace("securityDetailSourceFormat", defaultValue: "Source: \(sourceDisplayName(source))"))
        case let .coreWLANClassifications(classifications):
            string(.beaconTrace(
                "securityDetailMacOSFormat",
                defaultValue: "macOS: \(classifications.map(\.displayName).joined(separator: ", "))"
            ))
        case let .rawSuiteSelector(selector):
            string(.beaconTrace("securityDetailRawSelectorFormat", defaultValue: "Raw selector: \(selector.displayValue)"))
        case let .warning(warning):
            string(.beaconTrace("securityDetailWarningFormat", defaultValue: "Warning: \(securityWarningDisplayName(warning))"))
        }
    }

    private static func securityTableDetailLine(_ evidence: SecurityDetailEvidence) -> String? {
        switch evidence {
        case .rawSuiteSelector:
            nil
        case .warning(.unknownSuiteSelector):
            string(.beaconTrace(
                "securityWarningUnsupportedDetail",
                defaultValue: "Unsupported security detail found"
            ))
        default:
            securityDetailLine(evidence)
        }
    }

    private static func pmfStatusDisplayName(_ status: SecurityPMFStatus) -> String {
        switch status {
        case .required:
            string(.beaconTrace("securityPMFRequired", defaultValue: "Required"))
        case .capableNotRequired:
            string(.beaconTrace("securityPMFCapableNotRequired", defaultValue: "Capable, not required"))
        case .capable:
            string(.beaconTrace("securityPMFCapable", defaultValue: "Capable"))
        case .notCapable:
            string(.beaconTrace("securityPMFNotCapable", defaultValue: "Not capable"))
        case .unknown:
            string(.beaconTrace("securityPMFUnknown", defaultValue: "Unknown"))
        }
    }

    private static func sourceDisplayName(_ source: SecurityDataSource) -> String {
        switch source {
        case .coreWLAN:
            string(.beaconTrace("securitySourceCoreWLAN", defaultValue: "CoreWLAN fallback"))
        case .coreWLANInformationElements:
            string(.beaconTrace("securitySourceCoreWLANInformationElements", defaultValue: "CoreWLAN information elements"))
        case .derived:
            string(.beaconTrace("securitySourceDerived", defaultValue: "Derived"))
        }
    }

    private static func securityWarningDisplayName(_ warning: SecurityWarning) -> String {
        switch warning {
        case .malformedInformationElement:
            string(.beaconTrace(
                "securityWarningMalformedInformationElement",
                defaultValue: "Malformed information element"
            ))
        case .pmfRequiredMissing:
            string(.beaconTrace("securityWarningPMFRequiredMissing", defaultValue: "PMF required is missing"))
        case let .unknownSuiteSelector(selector):
            string(.beaconTrace(
                "securityWarningUnknownSuiteSelectorFormat",
                defaultValue: "Unknown suite selector \(selector.displayValue)"
            ))
        case .incompleteEnterprise192Bit:
            string(.beaconTrace(
                "securityWarningIncompleteEnterprise192Bit",
                defaultValue: "Incomplete WPA3 Enterprise 192-bit suite"
            ))
        }
    }

    static func scanErrorDescription(_ error: ScanError) -> String {
        switch error {
        case .permissionRequired:
            string(.beaconTrace(
                "scanErrorPermissionRequired",
                defaultValue: "Location permission is required before Wi-Fi scanning."
            ))
        case .interfaceUnavailable:
            string(.beaconTrace("scanErrorInterfaceUnavailable", defaultValue: "Wi-Fi interface is unavailable."))
        case .unsupportedEnvironment, .scanFailed:
            string(.scanErrorUnexpected)
        }
    }

    static func signalAccessibilityValue(rssi: Int, percentage: Int) -> String {
        let rssiText = rssi.formatted(.number)
        let percentageText = percentage.formatted(.number)
        return string(.beaconTrace(
            "signalAccessibilityValueFormat",
            defaultValue: "\(rssiText) dBm, \(percentageText) percent"
        ))
    }

    static func uncertaintyDescription(_ uncertainty: ChannelGraphUncertainty) -> String {
        switch uncertainty {
        case .none:
            string(.beaconTrace("channelUncertaintyNone", defaultValue: "No uncertainty"))
        case .unknownWidth:
            string(.beaconTrace("channelUncertaintyUnknownWidth", defaultValue: "Width unknown"))
        case .unknownBand:
            string(.beaconTrace("channelUncertaintyUnknownBand", defaultValue: "Band unknown"))
        case .invalidPrimaryChannel:
            string(.beaconTrace("channelUncertaintyInvalidPrimary", defaultValue: "Invalid primary channel"))
        case .ambiguousWideCenter:
            string(.beaconTrace("channelUncertaintyAmbiguousWideCenter", defaultValue: "Wide channel center ambiguous"))
        case .notExposedByAPI:
            string(.beaconTrace("channelUncertaintyNotExposed", defaultValue: "Not exposed by CoreWLAN"))
        }
    }

    static func channelOccupancyAccessibilityValue(
        channel: Int,
        widthDescription: String,
        uncertainty: ChannelGraphUncertainty,
        rssi: Int
    ) -> String {
        let channelText = channel.formatted(.number)
        let rssiText = rssi.formatted(.number)
        let uncertaintyText = uncertaintyDescription(uncertainty)
        return string(.beaconTrace(
            "channelOccupancyAccessibilityValueFormat",
            defaultValue: "Advertised footprint, not live spectrum or traffic. Primary channel \(channelText), width \(widthDescription), RSSI \(rssiText) dBm, \(uncertaintyText)"
        ))
    }

    static func channelOccupancyAccessibilityRow(
        displayName: String,
        displayNameIsPlaceholder: Bool = false,
        privacyModeEnabled: Bool = false,
        channel: Int,
        widthDescription: String,
        uncertainty: ChannelGraphUncertainty,
        rssi: Int
    ) -> String {
        let localizedDisplayName = privacyModeEnabled
            ? privacyNetworkAccessibilityLabel(displayName, isPlaceholder: displayNameIsPlaceholder)
            : networkDisplayName(displayName, isPlaceholder: displayNameIsPlaceholder)
        let channelText = channel.formatted(.number)
        let rssiText = rssi.formatted(.number)
        let uncertaintyText = uncertaintyDescription(uncertainty)
        return string(.beaconTrace(
            "channelOccupancyAccessibilityRowFormat",
            defaultValue: "\(localizedDisplayName), advertised channel footprint, not live spectrum or traffic. Primary channel \(channelText), width \(widthDescription), RSSI \(rssiText) dBm, \(uncertaintyText)"
        ))
    }

    static func channelLabel(_ channel: Int) -> String {
        let channelText = channel.formatted(.number)
        return string(.beaconTrace("channelShortFormat", defaultValue: "Ch \(channelText)"))
    }

    static func percentValue(_ percentage: Int) -> String {
        let percentageText = percentage.formatted(.number)
        return string(.beaconTrace("percentValueFormat", defaultValue: "\(percentageText)%"))
    }

    static func dbmValue(_ rssi: Int) -> String {
        let rssiText = rssi.formatted(.number)
        return string(.beaconTrace("dbmValueFormat", defaultValue: "\(rssiText) dBm"))
    }
}
