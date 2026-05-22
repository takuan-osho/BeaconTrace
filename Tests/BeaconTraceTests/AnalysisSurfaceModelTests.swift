import BeaconTraceCore
import Foundation
import Testing

@Suite("Analysis surface models")
struct AnalysisSurfaceModelTests {
    @Test("Maps RSSI to clamped signal quality")
    func mapsSignalQuality() {
        #expect(SignalQuality(rssi: -95).percentage == 0)
        #expect(SignalQuality(rssi: -65).percentage == 50)
        #expect(SignalQuality(rssi: -35).percentage == 100)
        #expect(SignalQuality(rssi: -48).category == .excellent)
        #expect(SignalQuality(rssi: -68).category == .fair)
    }

    @Test("Orders strongest signals by RSSI")
    func ordersStrongestSignals() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Weak", rssi: -82, channel: 1),
            network(ssid: "Strong", rssi: -48, channel: 6),
            network(ssid: "Middle", rssi: -65, channel: 11)
        ])

        #expect(model.strongestSignals().map(\.displayName) == ["Strong", "Middle", "Weak"])
    }

    @Test("Strongest signals use deterministic same RSSI tie-breaks")
    func strongestSignalsUseDeterministicSameRSSITieBreaks() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Alpha-SENTINEL", rssi: -50, channel: 6, bssidValue: "aa:bb:cc:dd:ee:01"),
            network(ssid: "Zebra-SENTINEL", rssi: -50, channel: 1, bssidValue: "aa:bb:cc:dd:ee:02")
        ])

        #expect(model.strongestSignals().map(\.displayName) == ["Alpha-SENTINEL", "Zebra-SENTINEL"])
    }

    @Test("Strongest signals prefer named SSIDs before BSSID-only rows")
    func strongestSignalsPreferNamedSSIDsBeforeBSSIDOnlyRows() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: nil, rssi: -50, channel: 1, bssidValue: "00:00:00:00:00:01"),
            network(ssid: "Named", rssi: -50, channel: 1, bssidValue: "ff:ff:ff:ff:ff:ff")
        ])

        #expect(model.strongestSignals().map(\.displayName) == ["Named", "00:00:00:00:00:01"])
    }

    @Test("Builds channel occupancy from channel blocks")
    func buildsChannelOccupancy() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Connected", rssi: -57, channel: 6, widthMHz: 40, isConnected: true),
            network(ssid: "Hidden", rssi: -76, channel: 36, band: .fiveGHz, widthMHz: 80)
        ])

        let twoPointFour = model.channelOccupancy(for: .twoPointFourGHz)

        #expect(twoPointFour.count == 1)
        #expect(twoPointFour[0].displayName == "Connected")
        #expect(twoPointFour[0].widthMHz == 40)
        #expect(twoPointFour[0].lowerChannel == 2427.0)
        #expect(twoPointFour[0].upperChannel == 2447.0)
        #expect(twoPointFour[0].isConnected)
    }

    @Test("Channel occupancy uses deterministic same channel tie-breaks")
    func channelOccupancyUsesDeterministicSameChannelTieBreaks() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Narrow", rssi: -50, channel: 6, widthMHz: 20, bssidValue: "aa:bb:cc:dd:ee:01"),
            network(ssid: "Wide", rssi: -50, channel: 6, widthMHz: 40, bssidValue: "aa:bb:cc:dd:ee:02")
        ])

        #expect(model.channelOccupancy(for: .twoPointFourGHz).map(\.displayName) == ["Wide", "Narrow"])
    }

    @Test("Channel occupancy ordering is stable when measured fields tie")
    func channelOccupancyOrderingIsStableWhenMeasuredFieldsTie() {
        let networks = [
            network(ssid: "Second", rssi: -50, channel: 6, widthMHz: 20, bssidValue: "aa:bb:cc:dd:ee:02"),
            network(ssid: "First", rssi: -50, channel: 6, widthMHz: 20, bssidValue: "aa:bb:cc:dd:ee:01")
        ]

        let forward = AnalysisSurfaceModel(networks: networks)
            .channelOccupancy(for: .twoPointFourGHz)
            .map(\.id)
        let reversed = AnalysisSurfaceModel(networks: networks.reversed())
            .channelOccupancy(for: .twoPointFourGHz)
            .map(\.id)

        #expect(forward == reversed)
        #expect(forward == [
            NetworkObservationID(ssid: "First", bssid: BSSID("aa:bb:cc:dd:ee:01")),
            NetworkObservationID(ssid: "Second", bssid: BSSID("aa:bb:cc:dd:ee:02"))
        ])
    }

    @Test("Builds trapezoid channel footprint curves")
    func buildsTrapezoidChannelFootprintCurves() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Connected", rssi: -57, channel: 6, widthMHz: 40, isConnected: true)
        ])

        let row = model.channelOccupancy(for: .twoPointFourGHz)[0]

        #expect(row.channelDomain == 2427.0...2447.0)
        #expect(row.primaryCenterFrequencyMHz == 2437)
        #expect(row.estimatedSignal(at: 2437.0) == -57.0)
        #expect(row.estimatedSignal(at: 2433.0) == -57.0)
        #expect(row.estimatedSignal(at: 2441.0) == -57.0)
        #expect(row.estimatedSignal(at: 2427.0) == ChannelOccupancyModel.noiseFloorRSSI)
        #expect(row.estimatedSignal(at: 2447.0) == ChannelOccupancyModel.noiseFloorRSSI)
        #expect(row.estimatedSignal(at: 2432.0) > row.estimatedSignal(at: 2428.0))
        #expect(row.estimatedSignal(at: 2442.0) > row.estimatedSignal(at: 2446.0))
    }

    @Test("Uses the same plateau fraction for points and estimated signal")
    func usesSamePlateauFractionForPointsAndEstimatedSignal() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Connected", rssi: -57, channel: 6, widthMHz: 40, isConnected: true)
        ])

        let row = model.channelOccupancy(for: .twoPointFourGHz)[0]
        let points = row.footprintSegments[0].points(peakRSSI: row.visiblePeakRSSI)
        let center = (row.channelDomain.lowerBound + row.channelDomain.upperBound) / 2
        let halfWidth = (row.channelDomain.upperBound - row.channelDomain.lowerBound) / 2
        let plateauHalfWidth = halfWidth * ChannelOccupancyModel.footprintPlateauFraction

        #expect(points[1].x == center - plateauHalfWidth)
        #expect(row.estimatedSignal(at: points[1].x) == points[1].y)
        #expect(points[2].x == center + plateauHalfWidth)
        #expect(row.estimatedSignal(at: points[2].x) == points[2].y)
    }

    @Test("Keeps non-contiguous channel segments separate")
    func keepsNonContiguousChannelSegmentsSeparate() {
        let segments = [
            ChannelSegment(centerFrequencyMHz: 5210, widthMHz: 80, role: .occupied, source: .parsedInformationElement),
            ChannelSegment(centerFrequencyMHz: 5775, widthMHz: 80, role: .occupied, source: .parsedInformationElement)
        ]
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "EightyPlusEighty", rssi: -52, channel: 36, band: .fiveGHz, widthMHz: 160, segments: segments)
        ])

        let row = model.channelOccupancy(for: .fiveGHz)[0]

        #expect(row.channelDomains == [5170.0...5250.0, 5735.0...5815.0])
        #expect(row.estimatedSignal(at: 5490.0) == ChannelOccupancyModel.noiseFloorRSSI)
        #expect(row.estimatedSignal(at: 5210.0) == -52.0)
        #expect(row.estimatedSignal(at: 5775.0) == -52.0)
    }

    @Test("Preserves unknown width in channel footprint details")
    func preservesUnknownWidthInChannelFootprintDetails() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Unknown Width", rssi: -55, channel: 36, band: .fiveGHz, widthMHz: nil)
        ])

        let row = model.channelOccupancy(for: .fiveGHz)[0]

        #expect(row.widthMHz == nil)
        #expect(row.widthDescription == "Unknown")
        #expect(row.uncertainty == .unknownWidth)
        #expect(row.channelDomains == [5170.0...5190.0])
    }

    @Test("Preserves punctured footprint segment state")
    func preservesPuncturedFootprintSegmentState() {
        let segments = [
            ChannelSegment(centerFrequencyMHz: 5180, widthMHz: 20, role: .occupied, source: .parsedInformationElement),
            ChannelSegment(centerFrequencyMHz: 5200, widthMHz: 20, role: .occupied, isPunctured: true, source: .parsedInformationElement)
        ]
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Punctured", rssi: -52, channel: 36, band: .fiveGHz, widthMHz: 80, segments: segments)
        ])

        let row = model.channelOccupancy(for: .fiveGHz)[0]

        #expect(row.footprintSegments.map(\.isPunctured) == [false, true])
        #expect(row.footprintSegments[1].points(peakRSSI: row.visiblePeakRSSI).map(\.y) == [
            ChannelOccupancyModel.noiseFloorRSSI,
            -52.0,
            -52.0,
            ChannelOccupancyModel.noiseFloorRSSI
        ])
    }

    @Test("Maps stronger RSSI to taller footprint")
    func mapsStrongerRSSIToTallerFootprint() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Strong", rssi: -40, channel: 1, bssidValue: "aa:bb:cc:dd:ee:01"),
            network(ssid: "Weak", rssi: -80, channel: 11, bssidValue: "aa:bb:cc:dd:ee:02")
        ])

        let rows = model.channelOccupancy(for: .twoPointFourGHz)
        let strong = rows.first { $0.displayName == "Strong" }
        let weak = rows.first { $0.displayName == "Weak" }

        #expect(strong?.visiblePeakRSSI == -40.0)
        #expect(weak?.visiblePeakRSSI == -80.0)
        #expect((strong?.visiblePeakRSSI ?? .zero) > (weak?.visiblePeakRSSI ?? .zero))
    }

    @Test("Clamps channel occupancy curve peaks to chart ceiling")
    func clampsChannelOccupancyCurvePeaks() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Very Strong", rssi: -20, channel: 6, widthMHz: 20)
        ])

        let row = model.channelOccupancy(for: .twoPointFourGHz)[0]

        #expect(row.visiblePeakRSSI == ChannelOccupancyModel.chartCeilingRSSI)
        #expect(row.estimatedSignal(at: 2437.0) == ChannelOccupancyModel.chartCeilingRSSI)
    }

    @Test("Clamps weak channel occupancy peaks to the noise floor")
    func clampsWeakChannelOccupancyPeaksToNoiseFloor() {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Too Weak", rssi: -100, channel: 6, widthMHz: 20)
        ])

        let row = model.channelOccupancy(for: .twoPointFourGHz)[0]

        #expect(row.visiblePeakRSSI == ChannelOccupancyModel.noiseFloorRSSI)
        #expect(row.estimatedSignal(at: 2437.0) == ChannelOccupancyModel.noiseFloorRSSI)
        #expect(row.estimatedSignal(at: 2436.0) == ChannelOccupancyModel.noiseFloorRSSI)
    }

    @Test("Supports empty network lists")
    func supportsEmptyNetworkLists() {
        let model = AnalysisSurfaceModel(networks: [])

        #expect(model.signalRows.isEmpty)
        #expect(model.channelOccupancy.isEmpty)
    }

    @Test("Keeps typed security and comparable security sort value")
    func keepsTypedSecurityAndComparableSecuritySortValue() throws {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Legacy 10", rssi: -40, channel: 1, security: .legacy("Legacy 10")),
            network(ssid: "Legacy 2", rssi: -45, channel: 36, band: .fiveGHz, security: .legacy("Legacy 2")),
            network(ssid: "Open", rssi: -50, channel: 6, security: .open),
            network(ssid: "WPA2", rssi: -60, channel: 11, security: .wpa2Personal)
        ])

        let rows = model.signalRows.sorted { first, second in
            first.securitySortValue < second.securitySortValue
        }

        #expect(try #require(model.signalRows.first { $0.displayName == "Open" }).security == .open)
        #expect(rows.map(\.security) == [.open, .wpa2Personal, .legacy("Legacy 2"), .legacy("Legacy 10")])
    }

    @Test("Builds security display details from parsed evidence")
    func buildsSecurityDisplayDetailsFromParsedEvidence() throws {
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
            warnings: [.unknownSuiteSelector(selector)],
            coreWlanClassifications: [.wpa3Enterprise],
            sourcePriority: [.coreWLANInformationElements]
        )
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: "Enterprise", rssi: -40, channel: 36, securityInfo: security)
        ])

        let row = try #require(model.signalRows.first)

        #expect(row.security == .wpa3Enterprise192Bit)
        #expect(row.securityBadge == .highSecurity)
        #expect(row.securitySource == .coreWLANInformationElements)
        #expect(row.securityDetailText.localizedStandardContains("AKM: Suite-B-192, Unknown"))
        #expect(row.securityDetailText.localizedStandardContains("Pairwise: GCMP-256"))
        #expect(row.securityDetailText.localizedStandardContains("Group management: BIP-GMAC-256"))
        #expect(row.securityDetailText.localizedStandardContains("PMF: Required"))
        #expect(row.securityDetailText.localizedStandardContains("Source: CoreWLAN information elements"))
        #expect(row.securityDetailText.localizedStandardContains("macOS: WPA3 Enterprise"))
        #expect(row.securityDetailText.localizedStandardContains("Raw selector: 00-0F-AC:99"))
    }

    @Test("Marks TKIP security rows as legacy weak")
    func marksTKIPSecurityRowsAsLegacyWeak() throws {
        let model = AnalysisSurfaceModel(networks: [
            network(
                ssid: "Mixed Enterprise",
                rssi: -40,
                channel: 36,
                securityInfo: SecurityInfo(
                    kind: .wpaWpa2Enterprise,
                    hasWPAInformationElement: true,
                    hasRSNInformationElement: true,
                    akmSuites: [.enterprise],
                    pairwiseCiphers: [.tkip, .ccmp]
                )
            )
        ])

        let row = try #require(model.signalRows.first)

        #expect(row.securityBadge == .legacyWeak)
    }

    @Test(
        "Maps security kinds to user-facing badges",
        arguments: [
            (SecurityKind.open, SecurityBadge.insecure),
            (.insecureLegacySecurity, .insecure),
            (.wpaPersonal, .legacy),
            (.wpaEnterprise, .legacy),
            (.wpaWpa2Personal, .legacy),
            (.wpaWpa2Enterprise, .legacy),
            (.wpa2Personal, .standard),
            (.wpa2Enterprise, .standard),
            (.wpa2Wpa3Personal, .compatibilityMode),
            (.wpa2Wpa3Enterprise, .compatibilityMode),
            (.enhancedOpenTransition, .compatibilityMode),
            (.wpa3Personal, .strong),
            (.wpa3Enterprise, .strong),
            (.wpa3Enterprise192Bit, .highSecurity),
            (.owe, .encryptedNotAuthenticated),
            (.unsupportedOrUnrecognizedRSN, .unknown),
            (.unknown, .unknown),
            (.legacy("Vendor"), .unknown)
        ]
    )
    func mapsSecurityKindsToUserFacingBadges(
        kind: SecurityKind,
        badge: SecurityBadge
    ) throws {
        let model = AnalysisSurfaceModel(networks: [
            network(ssid: kind.displayName, rssi: -40, channel: 1, security: kind)
        ])

        let row = try #require(model.signalRows.first)

        #expect(row.securityBadge == badge)
    }

    @Test("TKIP overrides otherwise stronger badge")
    func tkipOverridesOtherwiseStrongerBadge() throws {
        let model = AnalysisSurfaceModel(networks: [
            network(
                ssid: "TKIP WPA3",
                rssi: -40,
                channel: 1,
                securityInfo: SecurityInfo(
                    kind: .wpa3Personal,
                    hasWPAInformationElement: false,
                    hasRSNInformationElement: true,
                    pairwiseCiphers: [.tkip]
                )
            )
        ])

        let row = try #require(model.signalRows.first)

        #expect(row.securityBadge == .legacyWeak)
    }

    @Test("Marks CoreWLAN WPA3 enterprise transition fallback as compatibility mode")
    func marksCoreWLANWPA3EnterpriseTransitionFallbackAsCompatibilityMode() throws {
        let model = AnalysisSurfaceModel(networks: [
            network(
                ssid: "Enterprise Transition",
                rssi: -40,
                channel: 1,
                securityInfo: SecurityInfo(
                    kind: .wpa2Wpa3Enterprise,
                    hasWPAInformationElement: false,
                    hasRSNInformationElement: false,
                    isTransitionMode: true,
                    coreWlanClassifications: [.wpa2Enterprise, .wpa3Enterprise],
                    sourcePriority: [.coreWLAN]
                )
            )
        ])

        let row = try #require(model.signalRows.first)

        #expect(row.securityBadge == .compatibilityMode)
        #expect(row.securitySource == .coreWLAN)
    }

    @Test("Distinguishes literal hidden SSIDs from placeholders")
    func distinguishesLiteralHiddenSSIDFromPlaceholders() {
        let literalHiddenSSID = network(ssid: "(hidden)", rssi: -60, channel: 1)
        let placeholderNetwork = network(ssid: nil, rssi: -70, channel: 6, includesBSSID: false)
        let model = AnalysisSurfaceModel(networks: [literalHiddenSSID, placeholderNetwork])

        let literalRow = model.signalRows.first { $0.id == literalHiddenSSID.id }
        let placeholderRow = model.signalRows.first { $0.id == placeholderNetwork.id }

        #expect(literalRow?.displayName == "(hidden)")
        #expect(literalRow?.displayNameIsPlaceholder == false)
        #expect(placeholderRow?.displayName == "(hidden)")
        #expect(placeholderRow?.displayNameIsPlaceholder == true)
    }

    @Test("Redacts sensitive identifiers in privacy mode")
    func redactsSensitiveIdentifiersInPrivacyMode() {
        let networks = [
            network(ssid: "SHORT-SENTINEL", rssi: -40, channel: 1, bssidValue: "aa:bb:cc:dd:ee:01"),
            network(
                ssid: "VERY-LONG-SENTINEL-NETWORK-NAME",
                rssi: -55,
                channel: 6,
                bssidValue: "aa:bb:cc:dd:ee:02"
            ),
            network(ssid: nil, rssi: -70, channel: 11, bssidValue: "aa:bb:cc:dd:ee:03")
        ]
        let privacyContext = PrivacyDisplayContext(mode: .privacy, networks: networks)
        let model = AnalysisSurfaceModel(networks: networks, privacyContext: privacyContext)

        let renderedText = model.signalRows
            .flatMap { [$0.displayName, $0.bssid] }
            .joined(separator: " ")

        #expect(!renderedText.localizedStandardContains("SENTINEL"))
        #expect(!renderedText.localizedStandardContains("aa:bb:cc"))
        #expect(model.signalRows.map(\.displayName) == ["Network 01", "Network 02", "Network 03"])
        #expect(model.signalRows.allSatisfy { $0.bssid == "Protected" })
        #expect(model.signalRows.allSatisfy { !$0.displayNameIsPlaceholder })
    }

    @Test("Uses stable privacy aliases across analysis surfaces")
    func usesStablePrivacyAliasesAcrossAnalysisSurfaces() throws {
        let networks = [
            network(ssid: "Studio-SENTINEL", rssi: -42, channel: 1, bssidValue: "aa:bb:cc:dd:ee:01"),
            network(ssid: "Lab-SENTINEL", rssi: -55, channel: 6, bssidValue: "aa:bb:cc:dd:ee:02")
        ]
        let privacyContext = PrivacyDisplayContext(mode: .privacy, networks: networks)
        let model = AnalysisSurfaceModel(networks: networks, privacyContext: privacyContext)

        let signalRow = try #require(model.signalRows.first { $0.id == networks[0].id })
        let occupancyRow = try #require(model.channelOccupancy.first { $0.id == networks[0].id })

        #expect(signalRow.displayName == "Network 01")
        #expect(occupancyRow.displayName == "Network 01")
    }

    @Test("Removes connected network indicators in privacy mode")
    func removesConnectedNetworkIndicatorsInPrivacyMode() {
        let networks = [
            network(
                ssid: "Connected-SENTINEL",
                rssi: -42,
                channel: 1,
                isConnected: true,
                bssidValue: "aa:bb:cc:dd:ee:01"
            )
        ]
        let privacyContext = PrivacyDisplayContext(mode: .privacy, networks: networks)
        let model = AnalysisSurfaceModel(networks: networks, privacyContext: privacyContext)

        #expect(model.signalRows[0].isConnected == false)
        #expect(model.signalRows[0].connectedSortValue == 0)
        #expect(model.channelOccupancy[0].isConnected == false)
    }

    @Test("Privacy aliases do not preserve source length")
    func privacyAliasesDoNotPreserveSourceLength() {
        let networks = [
            network(ssid: "A", rssi: -45, channel: 1, bssidValue: "aa:bb:cc:dd:ee:01"),
            network(ssid: "Extremely-Long-Private-Network-Sentinel", rssi: -50, channel: 6, bssidValue: "aa:bb:cc:dd:ee:02")
        ]
        let privacyContext = PrivacyDisplayContext(mode: .privacy, networks: networks)
        let model = AnalysisSurfaceModel(networks: networks, privacyContext: privacyContext)

        #expect(model.signalRows[0].displayName.count == "Network 01".count)
        #expect(model.signalRows[1].displayName.count == "Network 02".count)
        #expect(model.signalRows[0].displayName.count != networks[0].ssid?.count)
        #expect(model.signalRows[1].displayName.count != networks[1].ssid?.count)
    }

    @Test("Privacy equal RSSI ordering does not follow raw SSID lexical order")
    func privacyEqualRSSIOrderingDoesNotFollowRawSSIDLexicalOrder() {
        let networks = [
            network(ssid: "Zebra-SENTINEL", rssi: -50, channel: 1, bssidValue: "aa:bb:cc:dd:ee:01"),
            network(ssid: "Alpha-SENTINEL", rssi: -50, channel: 6, bssidValue: "aa:bb:cc:dd:ee:02")
        ]
        let privacyContext = PrivacyDisplayContext(mode: .privacy, networks: networks)
        let model = AnalysisSurfaceModel(networks: networks, privacyContext: privacyContext)

        #expect(model.signalRows.map(\.displayName) == ["Network 01", "Network 02"])
    }

    @Test("Privacy row ordering uses aliases when measurement fields tie")
    func privacyRowOrderingUsesAliasesWhenMeasurementFieldsTie() {
        let networks = [
            network(ssid: "Zebra-SENTINEL", rssi: -50, channel: 6, bssidValue: "aa:bb:cc:dd:ee:02"),
            network(ssid: "Alpha-SENTINEL", rssi: -50, channel: 6, bssidValue: "aa:bb:cc:dd:ee:01")
        ]
        let privacyContext = PrivacyDisplayContext(mode: .privacy, networks: networks)
        let model = AnalysisSurfaceModel(networks: networks.reversed(), privacyContext: privacyContext)
        let expectedIDs = networks.sorted(by: NetworkOrdering.privacyAliasPrecedes).map(\.id)

        #expect(model.signalRows.map(\.displayName) == ["Network 01", "Network 02"])
        #expect(model.signalRows.map(\.id) == expectedIDs)
    }

    @Test("Privacy aliases are stable across input permutations")
    func privacyAliasesAreStableAcrossInputPermutations() {
        let networks = [
            network(ssid: "Alpha-SENTINEL", rssi: -60, channel: 11, bssidValue: "aa:bb:cc:dd:ee:01"),
            network(ssid: "Zebra-SENTINEL", rssi: -40, channel: 1, bssidValue: "aa:bb:cc:dd:ee:02"),
            network(ssid: "Middle-SENTINEL", rssi: -50, channel: 6, bssidValue: "aa:bb:cc:dd:ee:03")
        ]
        let forwardContext = PrivacyDisplayContext(mode: .privacy, networks: networks)
        let reverseContext = PrivacyDisplayContext(mode: .privacy, networks: networks.reversed())

        for network in networks {
            #expect(forwardContext.displayName(for: network) == reverseContext.displayName(for: network))
        }

        #expect(forwardContext.displayName(for: networks[1]).value == "Network 01")
        #expect(forwardContext.displayName(for: networks[2]).value == "Network 02")
        #expect(forwardContext.displayName(for: networks[0]).value == "Network 03")
    }

    @Test("Privacy aliases are stable when only raw identifiers differ")
    func privacyAliasesAreStableWhenOnlyRawIdentifiersDiffer() {
        let networks = [
            network(ssid: "Alpha-SENTINEL", rssi: -50, channel: 6, bssidValue: "aa:bb:cc:dd:ee:01"),
            network(ssid: "Charlie-SENTINEL", rssi: -50, channel: 6, bssidValue: "aa:bb:cc:dd:ee:08")
        ]
        let forwardContext = PrivacyDisplayContext(mode: .privacy, networks: networks)
        let reverseContext = PrivacyDisplayContext(mode: .privacy, networks: networks.reversed())

        for network in networks {
            #expect(forwardContext.displayName(for: network) == reverseContext.displayName(for: network))
        }

        #expect(forwardContext.displayName(for: networks[0]).value == "Network 02")
        #expect(forwardContext.displayName(for: networks[1]).value == "Network 01")
    }

    private func network(
        ssid: String?,
        rssi: Int,
        channel: Int,
        band: WiFiBand = .twoPointFourGHz,
        widthMHz: Int? = 20,
        isConnected: Bool = false,
        includesBSSID: Bool = true,
        bssidValue: String? = nil,
        security: SecurityKind = .wpa2Personal,
        securityInfo: SecurityInfo? = nil,
        segments: [ChannelSegment] = []
    ) -> WiFiNetwork {
        let calculator = ChannelBlockCalculator()
        let suffixes = [
            1: "01",
            6: "06",
            11: "0b",
            36: "24"
        ]
        let rawBSSID = bssidValue ?? "00:11:22:33:44:\(suffixes[channel] ?? "ff")"
        let resolvedBSSID = includesBSSID ? BSSID(rawBSSID) : nil
        let calculatedChannel = calculator.channelInfo(primary: channel, band: band, widthMHz: widthMHz)
        let block = segments.first.map {
            Double($0.frequencyRangeMHz.lowerBound)...Double($0.frequencyRangeMHz.upperBound)
        } ?? calculatedChannel.block
        let resolvedSegments = segments.isEmpty ? calculatedChannel.segments : segments
        let uncertainty = segments.isEmpty ? calculatedChannel.uncertainty : .none
        return WiFiNetwork(
            id: NetworkObservationID(ssid: ssid, bssid: resolvedBSSID),
            ssid: ssid,
            bssid: resolvedBSSID,
            rssi: rssi,
            channel: ChannelInfo(
                primary: channel,
                band: band,
                widthMHz: widthMHz,
                block: block,
                segments: resolvedSegments,
                uncertainty: uncertainty
            ),
            security: securityInfo ?? SecurityInfo(
                kind: security,
                hasWPAInformationElement: false,
                hasRSNInformationElement: true
            ),
            isConnected: isConnected,
            observedAt: Date(timeIntervalSince1970: 0)
        )
    }
}
