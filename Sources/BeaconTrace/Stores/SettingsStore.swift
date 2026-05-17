import Foundation
import Observation

@Observable
@MainActor
final class SettingsStore {
    static let defaultAutoScanIntervalSeconds = 5.0
    static let autoScanIntervalRange = 3.0...10.0

    var defaultAutoScanEnabled: Bool {
        didSet {
            defaults.set(defaultAutoScanEnabled, forKey: Key.defaultAutoScanEnabled.rawValue)
        }
    }

    var autoScanIntervalSeconds: Double {
        didSet {
            let clampedValue = Self.clampedAutoScanInterval(autoScanIntervalSeconds)
            if autoScanIntervalSeconds != clampedValue {
                autoScanIntervalSeconds = clampedValue
            } else {
                defaults.set(autoScanIntervalSeconds, forKey: Key.autoScanIntervalSeconds.rawValue)
            }
        }
    }

    var syncChannelOccupancyBandWithSidebar: Bool {
        didSet {
            defaults.set(syncChannelOccupancyBandWithSidebar, forKey: Key.syncChannelOccupancyBandWithSidebar.rawValue)
        }
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.defaultAutoScanEnabled.rawValue: false,
            Key.autoScanIntervalSeconds.rawValue: Self.defaultAutoScanIntervalSeconds,
            Key.syncChannelOccupancyBandWithSidebar.rawValue: true
        ])

        defaultAutoScanEnabled = defaults.bool(forKey: Key.defaultAutoScanEnabled.rawValue)
        autoScanIntervalSeconds = Self.clampedAutoScanInterval(
            defaults.double(forKey: Key.autoScanIntervalSeconds.rawValue)
        )
        syncChannelOccupancyBandWithSidebar = defaults.bool(
            forKey: Key.syncChannelOccupancyBandWithSidebar.rawValue
        )

        defaults.set(autoScanIntervalSeconds, forKey: Key.autoScanIntervalSeconds.rawValue)
    }

    private static func clampedAutoScanInterval(_ value: Double) -> Double {
        min(max(value, autoScanIntervalRange.lowerBound), autoScanIntervalRange.upperBound)
    }

    private enum Key: String {
        case defaultAutoScanEnabled = "defaultAutoScanEnabled"
        case autoScanIntervalSeconds = "autoScanIntervalSeconds"
        case syncChannelOccupancyBandWithSidebar = "syncChannelOccupancyBandWithSidebar"
    }
}
