@testable import BeaconTraceFeature
import BeaconTraceCore
import Foundation
import Testing

@MainActor
@Suite("Localization formatting", .serialized)
struct LocalizationFormattingTests {
    @Test("Resolves Japanese strings from generated resources")
    func resolvesJapaneseStringsFromGeneratedResources() {
        #expect(localizedTemplate("general", locale: "ja") == "一般")
        #expect(localizedTemplate("settingsIntervalFormat", locale: "ja") == "%1$@ 秒ごとにスキャン")
    }

    @Test("Overrides simple and SwiftUI resource language")
    func overridesSimpleAndSwiftUIResourceLanguage() {
        withAppLanguage(.english) {
            #expect(L10n.string(.general) == "General")
            #expect(L10n.string(.appLanguageSystemDefault) == "System Default")
            #expect(L10n.string(.privacyModeDescription).localizedStandardContains("screenshots"))
        }

        withAppLanguage(.japanese) {
            #expect(L10n.string(.general) == "一般")
            #expect(L10n.string(.appLanguageSystemDefault) == "システムデフォルト")
            #expect(L10n.string(.privacyModeDescription).localizedStandardContains("スクリーンショット"))
        }
    }

    @Test("Overrides interpolated security and formatted strings")
    func overridesInterpolatedSecurityAndFormattedStrings() {
        withAppLanguage(.english) {
            #expect(L10n.settingsInterval(seconds: L10n.integer(5.0)) == "Scan every 5 seconds")
            #expect(L10n.securityDisplayName(.unknown) == "Unknown Security")
            #expect(L10n.securityDetailAccessibilityText(securityDetailEvidence).contains("Group cipher:"))
            #expect(L10n.signalAccessibilityValue(rssi: -43, percentage: 94) == "-43 dBm, 94 percent")
        }

        withAppLanguage(.japanese) {
            #expect(L10n.settingsInterval(seconds: L10n.integer(5.0)) == "5 秒ごとにスキャン")
            #expect(L10n.securityDisplayName(.unknown) == "不明なセキュリティ")
            #expect(L10n.securityDetailAccessibilityText(securityDetailEvidence).contains("グループ暗号:"))
            #expect(L10n.signalAccessibilityValue(rssi: -43, percentage: 94) == "-43 dBm、94 パーセント")
        }
    }

    @Test("Formats interval values without leaking placeholders")
    func formatsIntervalValuesWithoutLeakingPlaceholders() {
        assertFormatted(L10n.toolbarInterval(seconds: "5"), contains: ["5"])
        assertFormatted(L10n.settingsInterval(seconds: "5"), contains: ["5"])
    }

    @Test("Formats signal values without leaking placeholders")
    func formatsSignalValuesWithoutLeakingPlaceholders() {
        assertFormatted(L10n.string(.notConnected), contains: [])
        assertFormatted(L10n.percentValue(94), contains: ["94"])
        assertFormatted(L10n.dbmValue(-43), contains: ["-43"])
        assertFormatted(
            L10n.signalAccessibilityValue(rssi: -43, percentage: 94),
            contains: ["-43", "94"]
        )
    }

    @Test("Formats channel occupancy values without leaking placeholders")
    func formatsChannelOccupancyValuesWithoutLeakingPlaceholders() {
        assertFormatted(
            L10n.channelOccupancyAccessibilityValue(
                channel: 6,
                widthDescription: L10n.widthDescription(widthMHz: 40),
                uncertainty: .none,
                rssi: -61
            ),
            contains: ["6", "40", "-61"]
        )
        assertFormatted(
            L10n.channelOccupancyAccessibilityRow(
                displayName: "BeaconTrace-Lab",
                channel: 6,
                widthDescription: L10n.widthDescription(widthMHz: 40),
                uncertainty: .none,
                rssi: -61
            ),
            contains: ["BeaconTrace-Lab", "6", "40", "-61"]
        )
        assertFormatted(
            L10n.channelOccupancyAccessibilityValue(
                channel: 36,
                widthDescription: L10n.widthDescription(widthMHz: nil),
                uncertainty: .unknownWidth,
                rssi: -80
            ),
            contains: ["36", L10n.string(.widthUnknown), "-80"]
        )
    }

    @Test("Uses footprint wording for graph copy")
    func usesFootprintWordingForGraphCopy() {
        let title = localizedTemplate("channelFootprint", locale: "en")
        let settingsTitle = localizedTemplate("channelOccupancy", locale: "en")
        let axis = localizedTemplate("channelFrequencyAxis", locale: "en")
        let note = localizedTemplate("channelFootprintNote", locale: "en")
        let jaNote = localizedTemplate("channelFootprintNote", locale: "ja")

        #expect(title == "Channel Footprint")
        #expect(settingsTitle == "Channel Footprint")
        #expect(axis == "Wi-Fi Channel")
        #expect(note.localizedStandardContains("not a live spectrum"))
        #expect(jaNote.localizedStandardContains("実測スペクトラムではありません"))
        #expect(!title.localizedStandardContains("occupancy"))
        #expect(!settingsTitle.localizedStandardContains("occupancy"))
        #expect(!note.localizedStandardContains("traffic"))
        #expect(!note.localizedStandardContains("congestion"))
    }

    @Test("Localizes every typed security kind")
    func localizesEveryTypedSecurityKind() {
        for kind in typedSecurityKinds {
            let localizedName = L10n.securityDisplayName(kind)

            #expect(!localizedName.isEmpty)
            #expect(localizedName != "security\(kind.displayName)")
        }

        #expect(L10n.securityDisplayName(.legacy("Custom-Security")) == "Custom-Security")
        #expect(localizedTemplate("securityUnknown", locale: "en") == "Unknown Security")
        #expect(localizedTemplate("securityUnknown", locale: "ja") == "不明なセキュリティ")
    }

    @Test("Localizes every security badge")
    func localizesEverySecurityBadge() {
        for badge in securityBadges {
            let localizedName = L10n.securityBadgeDisplayName(badge)

            #expect(!localizedName.isEmpty)
            #expect(localizedName != "securityBadge\(badge)")
        }

        #expect(localizedTemplate("securityBadgeLegacyWeak", locale: "en") == "Legacy / weak")
        #expect(localizedTemplate("securityBadgeLegacyWeak", locale: "ja") == "レガシー / 弱い")
        #expect(localizedTemplate("securityBadgeHighSecurity", locale: "en") == "High security")
        #expect(localizedTemplate("securityBadgeHighSecurity", locale: "ja") == "高セキュリティ")
        #expect(localizedTemplate("securityBadgeEncryptedNotAuthenticated", locale: "en") == "Encrypted, not authenticated")
        #expect(localizedTemplate("securityBadgeEncryptedNotAuthenticated", locale: "ja") == "暗号化あり・認証なし")
    }

    @Test("Localizes every security source badge")
    func localizesEverySecuritySourceBadge() {
        #expect(!L10n.securitySourceBadgeDisplayName(.coreWLANInformationElements).isEmpty)
        #expect(!L10n.securitySourceBadgeDisplayName(.coreWLAN).isEmpty)
        #expect(!L10n.securitySourceBadgeDisplayName(.derived).isEmpty)
        #expect(localizedTemplate("securitySourceBadgeBeacon", locale: "en") == "Beacon")
        #expect(localizedTemplate("securitySourceBadgeMacOS", locale: "en") == "macOS")
        #expect(localizedTemplate("securitySourceBadgeDerived", locale: "en") == "Derived")
        #expect(localizedTemplate("securitySourceBadgeBeacon", locale: "ja") == "Beacon解析")
        #expect(localizedTemplate("securitySourceBadgeMacOS", locale: "ja") == "macOS")
        #expect(localizedTemplate("securitySourceBadgeDerived", locale: "ja") == "推定")
    }

    @Test("Formats localized security evidence for accessibility")
    func formatsLocalizedSecurityEvidenceForAccessibility() {
        let selector = RawSuiteSelector(oui: [0x00, 0x0f, 0xac], suiteType: 99, role: .akm)
        let security = SecurityInfo(
            kind: .wpa3Enterprise192Bit,
            hasWPAInformationElement: false,
            hasRSNInformationElement: true,
            akmSuites: [.suiteB192, .unknown],
            pairwiseCiphers: [.gcmp256],
            groupCipher: .gcmp256,
            groupManagementCipher: .bipGmac256,
            pmfCapable: true,
            pmfRequired: true,
            rawSuiteSelectors: [selector],
            coreWlanClassifications: [.wpa3Enterprise],
            sourcePriority: [.coreWLANInformationElements]
        )

        let detailText = L10n.securityDetailAccessibilityText(security.detailEvidence)

        assertFormatted(
            detailText,
            contains: [
                L10n.string(.beaconTrace("securityDetailAKMFormat", defaultValue: "AKM: \(AKMSuite.psk.rawValue)"))
                    .replacing(AKMSuite.psk.rawValue, with: ""),
                "Suite-B-192",
                "GCMP-256",
                "BIP-GMAC-256",
                "00-0F-AC:99"
            ]
        )
    }

    @Test("Formats explicit PMF not capable evidence")
    func formatsExplicitPMFNotCapableEvidence() {
        let security = SecurityInfo(
            kind: .wpa2Personal,
            hasWPAInformationElement: false,
            hasRSNInformationElement: true,
            pmfCapable: false,
            pmfRequired: false
        )

        let detailText = L10n.securityDetailAccessibilityText(security.detailEvidence)

        #expect(detailText.localizedStandardContains(L10n.string(.beaconTrace("securityPMFNotCapable", defaultValue: "Not capable"))))
        #expect(localizedTemplate("securityPMFNotCapable", locale: "ja") == "非対応")
    }

    @Test("Formats localized security warnings for accessibility")
    func formatsLocalizedSecurityWarningsForAccessibility() {
        let selector = RawSuiteSelector(oui: [0x00, 0x0f, 0xac], suiteType: 99, role: .akm)
        let security = SecurityInfo(
            kind: .unsupportedOrUnrecognizedRSN,
            hasWPAInformationElement: false,
            hasRSNInformationElement: true,
            warnings: [
                .malformedInformationElement,
                .pmfRequiredMissing,
                .unknownSuiteSelector(selector),
                .incompleteEnterprise192Bit
            ]
        )

        let detailText = L10n.securityDetailAccessibilityText(security.detailEvidence)

        assertFormatted(
            detailText,
            contains: [
                L10n.string(.beaconTrace(
                    "securityWarningMalformedInformationElement",
                    defaultValue: "Malformed information element"
                )),
                L10n.string(.beaconTrace("securityWarningPMFRequiredMissing", defaultValue: "PMF required is missing")),
                L10n.string(.beaconTrace(
                    "securityWarningUnknownSuiteSelectorFormat",
                    defaultValue: "Unknown suite selector \(selector.displayValue)"
                )),
                L10n.string(.beaconTrace(
                    "securityWarningIncompleteEnterprise192Bit",
                    defaultValue: "Incomplete WPA3 Enterprise 192-bit suite"
                ))
            ]
        )
    }

    @Test("Formats table security detail without raw selector payloads")
    func formatsTableSecurityDetailWithoutRawSelectorPayloads() {
        let selector = RawSuiteSelector(oui: [0x00, 0x0f, 0xac], suiteType: 99, role: .akm)
        let security = SecurityInfo(
            kind: .unsupportedOrUnrecognizedRSN,
            hasWPAInformationElement: false,
            hasRSNInformationElement: true,
            rawSuiteSelectors: [selector],
            warnings: [.unknownSuiteSelector(selector)]
        )

        let detailText = L10n.securityTableDetailAccessibilityText(security.detailEvidence)

        #expect(detailText.contains(L10n.string(.beaconTrace(
            "securityWarningUnsupportedDetail",
            defaultValue: "Unsupported security detail found"
        ))))
        #expect(!detailText.contains(selector.displayValue))
        #expect(!detailText.contains("Raw selector"))
    }

    @Test("Deduplicates table security unsupported detail warnings")
    func deduplicatesTableSecurityUnsupportedDetailWarnings() {
        let selectors = [
            RawSuiteSelector(oui: [0x00, 0x0f, 0xac], suiteType: 99, role: .akm),
            RawSuiteSelector(oui: [0x12, 0x34, 0x56], suiteType: 4, role: .groupCipher)
        ]
        let security = SecurityInfo(
            kind: .unsupportedOrUnrecognizedRSN,
            hasWPAInformationElement: false,
            hasRSNInformationElement: true,
            rawSuiteSelectors: selectors,
            warnings: selectors.map(SecurityWarning.unknownSuiteSelector)
        )

        let unsupportedDetail = L10n.string(.beaconTrace(
            "securityWarningUnsupportedDetail",
            defaultValue: "Unsupported security detail found"
        ))
        let detailLines = L10n.securityTableDetailAccessibilityText(security.detailEvidence)
            .components(separatedBy: "\n")

        #expect(detailLines.filter { $0 == unsupportedDetail }.count == 1)
        #expect(!detailLines.joined(separator: "\n").contains("Raw selector"))
    }

    private func assertFormatted(_ value: String, contains fragments: [String]) {
        #expect(!value.contains("%@"))
        #expect(!value.contains("%1$@"))
        #expect(!value.contains("%2$@"))
        #expect(!value.contains("%3$@"))
        #expect(!value.contains("%4$@"))

        for fragment in fragments {
            #expect(value.contains(fragment))
        }
    }

    private func withAppLanguage(_ language: AppLanguage, operation: () -> Void) {
        L10n.withAppLanguage(language, operation: operation)
    }

    private var securityDetailEvidence: [SecurityDetailEvidence] {
        [
            .groupCipher(.ccmp),
            .warning(.pmfRequiredMissing)
        ]
    }

    private func localizedTemplate(_ key: String, locale: String) -> String {
        guard
            let localizationURL = BeaconTraceResources.bundle.url(forResource: locale, withExtension: "lproj"),
            let localizationBundle = Bundle(url: localizationURL)
        else {
            return key
        }

        return localizationBundle.localizedString(forKey: key, value: nil, table: nil)
    }

    private var typedSecurityKinds: [SecurityKind] {
        [
            .open,
            .insecureLegacySecurity,
            .owe,
            .wpaPersonal,
            .wpaEnterprise,
            .wpaWpa2Personal,
            .wpaWpa2Enterprise,
            .wpa2Personal,
            .wpa2Wpa3Personal,
            .wpa3Personal,
            .wpa2Enterprise,
            .wpa2Wpa3Enterprise,
            .wpa3Enterprise,
            .wpa3Enterprise192Bit,
            .enhancedOpenTransition,
            .unsupportedOrUnrecognizedRSN,
            .unknown
        ]
    }

    private var securityBadges: [SecurityBadge] {
        [
            .insecure,
            .legacy,
            .legacyWeak,
            .standard,
            .compatibilityMode,
            .strong,
            .highSecurity,
            .encryptedNotAuthenticated,
            .unknown
        ]
    }
}

@Suite("Localization catalog")
struct LocalizationCatalogTests {
    @Test("Swift localization keys are present in the catalog")
    func swiftLocalizationKeysArePresentInCatalog() throws {
        let catalog = try loadCatalog()
        let callSites = try beaconTraceCallSites()

        #expect(!callSites.isEmpty)

        for callSite in callSites {
            #expect(catalog.strings.keys.contains(callSite.key), "Missing catalog key: \(callSite.key)")
        }
    }

    @Test("Literal English defaults match the catalog")
    func englishDefaultsMatchCatalog() throws {
        let catalog = try loadCatalog()
        let callSites = try beaconTraceCallSites()

        #expect(!callSites.isEmpty)

        for callSite in callSites {
            let catalogValue = catalog.strings[callSite.key]?.localizations["en"]?.stringUnit.value
            #expect(catalogValue == callSite.catalogDefaultValue, "Default drift for key: \(callSite.key)")
        }
    }

    @Test("Generated strings files match the catalog")
    func generatedStringsFilesMatchCatalog() throws {
        let catalog = try loadCatalog()

        try assertStringsFileMatchesCatalog(locale: "en", catalog: catalog)
        try assertStringsFileMatchesCatalog(locale: "ja", catalog: catalog)
    }

    private func beaconTraceCallSites() throws -> [BeaconTraceCallSite] {
        let sourceRoot = repositoryRoot.appending(path: "Sources/BeaconTraceFeature")
        let swiftFiles = FileManager.default.enumerator(at: sourceRoot, includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" } ?? []
        let pattern = #"beaconTrace\(\s*"([^"\\]+)"\s*,\s*defaultValue:\s*"((?:\\"|[^"])*)""#
        let regex = try NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators])

        return try swiftFiles.flatMap { fileURL in
            let source = try String(contentsOf: fileURL, encoding: .utf8)
            let range = NSRange(source.startIndex..<source.endIndex, in: source)
            return regex.matches(in: source, range: range).compactMap { match -> BeaconTraceCallSite? in
                guard
                    let keyRange = Range(match.range(at: 1), in: source),
                    let defaultRange = Range(match.range(at: 2), in: source)
                else {
                    return nil
                }

                return BeaconTraceCallSite(
                    key: String(source[keyRange]),
                    defaultValue: String(source[defaultRange]).replacing(#"\""#, with: #"""#)
                )
            }
        }
    }

    private func loadCatalog() throws -> StringCatalog {
        let catalogURL = repositoryRoot
            .appending(path: "Sources/BeaconTraceFeature/Resources/Localizable.xcstrings")
        let data = try Data(contentsOf: catalogURL)
        return try JSONDecoder().decode(StringCatalog.self, from: data)
    }

    private func assertStringsFileMatchesCatalog(locale: String, catalog: StringCatalog) throws {
        let strings = try loadStringsFile(locale: locale)
        let missingKeys = catalog.strings.keys.sorted().filter { catalog.strings[$0]?.localizations[locale] == nil }
        #expect(missingKeys.isEmpty, "Missing \(locale) localizations: \(missingKeys.joined(separator: ", "))")

        let expected = Dictionary(
            uniqueKeysWithValues: catalog.strings.compactMap { key, entry in
                entry.localizations[locale].map { (key, $0.stringUnit.value) }
            }
        )

        #expect(strings == expected)
    }

    private func loadStringsFile(locale: String) throws -> [String: String] {
        let stringsURL = repositoryRoot
            .appending(path: "Sources/BeaconTraceFeature/Resources/\(locale).lproj/Localizable.strings")
        let source = try String(contentsOf: stringsURL, encoding: .utf8)
        let pattern = #"^\s*"([^"]+)"\s*=\s*"((?:\\"|[^"])*)";"#
        let regex = try NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines])
        let range = NSRange(source.startIndex..<source.endIndex, in: source)
        let pairs: [(String, String)] = regex.matches(in: source, range: range).compactMap { match in
            guard
                let keyRange = Range(match.range(at: 1), in: source),
                let valueRange = Range(match.range(at: 2), in: source)
            else {
                return nil
            }

            return (String(source[keyRange]), String(source[valueRange]).replacing(#"\""#, with: #"""#))
        }

        return Dictionary(uniqueKeysWithValues: pairs)
    }

    private var repositoryRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }
}

private struct BeaconTraceCallSite {
    let key: String
    let defaultValue: String

    var catalogDefaultValue: String {
        var interpolationIndex = 0
        var result = ""
        var currentIndex = defaultValue.startIndex

        while currentIndex < defaultValue.endIndex {
            if defaultValue[currentIndex...].hasPrefix(#"\("#) {
                interpolationIndex += 1
                result += "%\(interpolationIndex)$@"
                currentIndex = indexAfterInterpolation(startingAt: currentIndex)
            } else if defaultValue[currentIndex] == "%" {
                result += "%%"
                currentIndex = defaultValue.index(after: currentIndex)
            } else {
                result.append(defaultValue[currentIndex])
                currentIndex = defaultValue.index(after: currentIndex)
            }
        }

        return result
    }

    private func indexAfterInterpolation(startingAt startIndex: String.Index) -> String.Index {
        var index = defaultValue.index(startIndex, offsetBy: 2)
        var depth = 1

        while index < defaultValue.endIndex {
            switch defaultValue[index] {
            case "(":
                depth += 1
            case ")":
                depth -= 1
                if depth == 0 {
                    return defaultValue.index(after: index)
                }
            default:
                break
            }

            index = defaultValue.index(after: index)
        }

        return defaultValue.endIndex
    }
}

private struct StringCatalog: Decodable {
    let strings: [String: StringCatalogEntry]
}

private struct StringCatalogEntry: Decodable {
    let localizations: [String: StringCatalogLocalization]
}

private struct StringCatalogLocalization: Decodable {
    let stringUnit: StringCatalogUnit
}

private struct StringCatalogUnit: Decodable {
    let value: String
}
