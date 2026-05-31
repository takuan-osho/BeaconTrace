import Foundation
import Observation

@Observable
@MainActor
final class SettingsStore {
    static let defaultAutoScanIntervalSeconds = 5.0
    static let autoScanIntervalRange = 3.0...10.0

    var defaultAutoScanEnabled: Bool {
        get { storedDefaultAutoScanEnabled }
        set {
            storedDefaultAutoScanEnabled = newValue
            defaults.set(newValue, forKey: Key.defaultAutoScanEnabled.rawValue)
        }
    }

    var autoScanIntervalSeconds: Double {
        get { storedAutoScanIntervalSeconds }
        set {
            let clampedValue = Self.clampedAutoScanInterval(newValue)
            storedAutoScanIntervalSeconds = clampedValue
            defaults.set(clampedValue, forKey: Key.autoScanIntervalSeconds.rawValue)
        }
    }

    var syncChannelOccupancyBandWithSidebar: Bool {
        get { storedSyncChannelOccupancyBandWithSidebar }
        set {
            storedSyncChannelOccupancyBandWithSidebar = newValue
            defaults.set(newValue, forKey: Key.syncChannelOccupancyBandWithSidebar.rawValue)
        }
    }

    var privacyModeEnabled: Bool {
        get { storedPrivacyModeEnabled }
        set {
            storedPrivacyModeEnabled = newValue
            defaults.set(newValue, forKey: Key.privacyModeEnabled.rawValue)
        }
    }

    var appLanguage: AppLanguage {
        get { storedAppLanguage }
        set {
            storedAppLanguage = newValue
            syncLocalizationBridge(with: newValue)
            defaults.set(newValue.rawValue, forKey: Key.appLanguage.rawValue)
        }
    }

    var appLocale: Locale {
        storedAppLanguage.locale
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let synchronizesLocalizationBridge: Bool
    private var storedDefaultAutoScanEnabled: Bool
    private var storedAutoScanIntervalSeconds: Double
    private var storedSyncChannelOccupancyBandWithSidebar: Bool
    private var storedPrivacyModeEnabled: Bool
    private var storedAppLanguage: AppLanguage

    init(defaults: UserDefaults = .standard, synchronizesLocalizationBridge: Bool = false) {
        self.defaults = defaults
        self.synchronizesLocalizationBridge = synchronizesLocalizationBridge
        defaults.register(defaults: [
            Key.defaultAutoScanEnabled.rawValue: false,
            Key.autoScanIntervalSeconds.rawValue: Self.defaultAutoScanIntervalSeconds,
            Key.syncChannelOccupancyBandWithSidebar.rawValue: true,
            Key.privacyModeEnabled.rawValue: false,
            Key.appLanguage.rawValue: AppLanguage.system.rawValue
        ])

        storedDefaultAutoScanEnabled = defaults.bool(forKey: Key.defaultAutoScanEnabled.rawValue)
        storedAutoScanIntervalSeconds = Self.clampedAutoScanInterval(
            defaults.double(forKey: Key.autoScanIntervalSeconds.rawValue)
        )
        storedSyncChannelOccupancyBandWithSidebar = defaults.bool(
            forKey: Key.syncChannelOccupancyBandWithSidebar.rawValue
        )
        storedPrivacyModeEnabled = defaults.bool(forKey: Key.privacyModeEnabled.rawValue)
        storedAppLanguage = Self.repairedAppLanguage(defaults: defaults)

        defaults.set(storedAutoScanIntervalSeconds, forKey: Key.autoScanIntervalSeconds.rawValue)
        defaults.set(storedAppLanguage.rawValue, forKey: Key.appLanguage.rawValue)
        syncLocalizationBridge(with: storedAppLanguage)
    }

    private static func clampedAutoScanInterval(_ value: Double) -> Double {
        min(max(value, autoScanIntervalRange.lowerBound), autoScanIntervalRange.upperBound)
    }

    private static func repairedAppLanguage(defaults: UserDefaults) -> AppLanguage {
        AppLanguage.repaired(rawValue: defaults.string(forKey: Key.appLanguage.rawValue))
    }

    private func syncLocalizationBridge(with language: AppLanguage) {
        guard synchronizesLocalizationBridge else {
            return
        }

        L10n.appLanguage = language
    }

    private enum Key: String {
        case defaultAutoScanEnabled = "defaultAutoScanEnabled"
        case autoScanIntervalSeconds = "autoScanIntervalSeconds"
        case syncChannelOccupancyBandWithSidebar = "syncChannelOccupancyBandWithSidebar"
        case privacyModeEnabled = "privacyModeEnabled"
        case appLanguage = "appLanguage"
    }
}
