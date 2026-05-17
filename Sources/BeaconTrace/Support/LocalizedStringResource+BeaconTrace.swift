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
    static let channelOccupancy = beaconTrace("channelOccupancy", defaultValue: "Channel Occupancy")
    static let connected = beaconTrace("connected", defaultValue: "Connected")
    static let defaultAutoScanEnabled = beaconTrace(
        "defaultAutoScanEnabled",
        defaultValue: "Enable Auto Scan at launch"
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
    static let matchChartBandToSidebar = beaconTrace(
        "matchChartBandToSidebar",
        defaultValue: "Match chart band to sidebar Band filter"
    )
    static let networks = beaconTrace("networks", defaultValue: "Networks")
    static let noScanYet = beaconTrace("noScanYet", defaultValue: "No scan yet")
    static let notAvailable = beaconTrace("notAvailable", defaultValue: "N/A")
    static let permissionRequired = beaconTrace("permissionRequired", defaultValue: "Permission required")
    static let ready = beaconTrace("ready", defaultValue: "Ready")
    static let rssi = beaconTrace("rssi", defaultValue: "RSSI")
    static let scan = beaconTrace("scan", defaultValue: "Scan")
    static let scanning = beaconTrace("scanning", defaultValue: "Scanning")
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

    static func beaconTrace(
        _ key: StaticString,
        defaultValue: String.LocalizationValue
    ) -> LocalizedStringResource {
        LocalizedStringResource(key, defaultValue: defaultValue, bundle: .atURL(Bundle.module.bundleURL))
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

    static func noBandNetworks(_ band: String) -> String {
        string(.beaconTrace("noBandNetworksFormat", defaultValue: "No \(band) networks are visible."))
    }

    static func signalAccessibilityValue(rssi: Int, percentage: Int) -> String {
        let rssiText = rssi.formatted(.number)
        let percentageText = percentage.formatted(.number)
        return string(.beaconTrace("signalAccessibilityValueFormat", defaultValue: "\(rssiText) dBm, \(percentageText) percent"))
    }

    static func channelOccupancyAccessibilityValue(channel: Int, widthMHz: Int, rssi: Int) -> String {
        let channelText = channel.formatted(.number)
        let widthText = widthMHz.formatted(.number)
        let rssiText = rssi.formatted(.number)
        return string(.beaconTrace(
            "channelOccupancyAccessibilityValueFormat",
            defaultValue: "Channel \(channelText), \(widthText) MHz, \(rssiText) dBm"
        ))
    }

    static func channelOccupancyAccessibilityRow(
        displayName: String,
        channel: Int,
        widthMHz: Int,
        rssi: Int
    ) -> String {
        let channelText = channel.formatted(.number)
        let widthText = widthMHz.formatted(.number)
        let rssiText = rssi.formatted(.number)
        return string(.beaconTrace(
            "channelOccupancyAccessibilityRowFormat",
            defaultValue: "\(displayName), Channel \(channelText), \(widthText) MHz, \(rssiText) dBm"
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
}
