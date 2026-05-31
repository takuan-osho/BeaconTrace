@testable import BeaconTraceFeature
import Foundation
import Testing

@MainActor
@Suite("Settings store")
struct SettingsStoreTests {
    @Test("Loads default preference values")
    func loadsDefaultPreferenceValues() {
        let defaults = makeDefaults()
        let store = SettingsStore(defaults: defaults)

        #expect(store.defaultAutoScanEnabled == false)
        #expect(store.autoScanIntervalSeconds == 5.0)
        #expect(store.syncChannelOccupancyBandWithSidebar == true)
        #expect(store.privacyModeEnabled == false)
        #expect(store.appLanguage == .system)
    }

    @Test("Persists updated preference values")
    func persistsUpdatedPreferenceValues() {
        let defaults = makeDefaults()
        let store = SettingsStore(defaults: defaults)

        store.defaultAutoScanEnabled = true
        store.autoScanIntervalSeconds = 8.0
        store.syncChannelOccupancyBandWithSidebar = false
        store.privacyModeEnabled = true
        store.appLanguage = .japanese

        let reloadedStore = SettingsStore(defaults: defaults)

        #expect(reloadedStore.defaultAutoScanEnabled == true)
        #expect(reloadedStore.autoScanIntervalSeconds == 8.0)
        #expect(reloadedStore.syncChannelOccupancyBandWithSidebar == false)
        #expect(reloadedStore.privacyModeEnabled == true)
        #expect(reloadedStore.appLanguage == .japanese)
    }

    @Test("Clamps auto scan interval to the supported range")
    func clampsAutoScanIntervalToSupportedRange() {
        let defaults = makeDefaults()
        let store = SettingsStore(defaults: defaults)

        store.autoScanIntervalSeconds = 1.0
        #expect(store.autoScanIntervalSeconds == 3.0)
        #expect(defaults.double(forKey: "autoScanIntervalSeconds") == 3.0)

        store.autoScanIntervalSeconds = 99.0
        #expect(store.autoScanIntervalSeconds == 10.0)
        #expect(defaults.double(forKey: "autoScanIntervalSeconds") == 10.0)
    }

    @Test("Repairs persisted auto scan intervals below the supported range")
    func repairsPersistedAutoScanIntervalsBelowSupportedRange() {
        let defaults = makeDefaults()
        defaults.set(1.0, forKey: "autoScanIntervalSeconds")

        let store = SettingsStore(defaults: defaults)

        #expect(store.autoScanIntervalSeconds == 3.0)
        #expect(defaults.double(forKey: "autoScanIntervalSeconds") == 3.0)
    }

    @Test("Repairs persisted auto scan intervals above the supported range")
    func repairsPersistedAutoScanIntervalsAboveSupportedRange() {
        let defaults = makeDefaults()
        defaults.set(99.0, forKey: "autoScanIntervalSeconds")

        let store = SettingsStore(defaults: defaults)

        #expect(store.autoScanIntervalSeconds == 10.0)
        #expect(defaults.double(forKey: "autoScanIntervalSeconds") == 10.0)
    }

    @Test("Persists English and Japanese language selections")
    func persistsEnglishAndJapaneseLanguageSelections() {
        let defaults = makeDefaults()
        let store = SettingsStore(defaults: defaults)

        store.appLanguage = .english
        #expect(SettingsStore(defaults: defaults).appLanguage == .english)

        store.appLanguage = .japanese
        #expect(SettingsStore(defaults: defaults).appLanguage == .japanese)
    }

    @Test("Repairs invalid persisted language values")
    func repairsInvalidPersistedLanguageValues() {
        let defaults = makeDefaults()
        defaults.set("klingon", forKey: "appLanguage")

        let store = SettingsStore(defaults: defaults)

        #expect(store.appLanguage == .system)
        #expect(defaults.string(forKey: "appLanguage") == AppLanguage.system.rawValue)
        #expect(SettingsStore(defaults: defaults).appLanguage == .system)
    }

    private func makeDefaults() -> UserDefaults {
        let suiteName = "BeaconTraceTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }
}
